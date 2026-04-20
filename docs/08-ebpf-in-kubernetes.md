# 08 — eBPF in Kubernetes

Why has eBPF become the default substrate for the cloud-native control
and data planes? Because every feature Kubernetes ships — Services,
NetworkPolicy, pod-to-pod networking, observability, security — ends up
as a question the kernel has to answer at packet rate, and eBPF lets you
answer it in the kernel instead of in a sidecar.

## 1. `kube-proxy` is a `nftables` program; Cilium is an eBPF program

The default `kube-proxy` implements `ClusterIP` services by programming
`iptables` (or `nftables`, or `ipvs`) rules. On a cluster with 10k
services, the rule count blows up and packet processing gets O(N).

**Cilium** replaces kube-proxy entirely. Every Service, every
NetworkPolicy, every pod routing decision is compiled to eBPF programs
attached at XDP, TC, or the socket layer. Lookups are O(1) hash-map
accesses. On cold paths it's 10–100× faster; the real win is that the
overhead does *not* grow with cluster size.

### Cilium dataplane sketch

```
  Pod A ──┐                                             ┌── Pod B
         [veth]                                         [veth]
            │                                               │
            │  TC ingress eBPF  (policy, L7 DNS)           │
            ▼                                               ▲
     ┌──────────────┐ identity lookup   ┌──────────────┐   │
     │ node kernel  │◀─────────────────▶│ node kernel  │───┘
     └──────────────┘  eBPF maps:       └──────────────┘
         │           lxc_map, policy,
         │ XDP       lb4/lb6, ct_map,
         │  (optional DDoS, LB)
        NIC
```

Every orange arrow is at least one eBPF program lookup.

## 2. `Tetragon` — runtime security

Tetragon is Cilium's sister project for runtime security: an operator and
agent that attaches eBPF tracepoints / LSM hooks to observe and
**enforce** policies on process execution, file access, and network
activity.

Declarative policy via `TracingPolicy` CRDs:

```yaml
apiVersion: cilium.io/v1alpha1
kind: TracingPolicy
metadata:
  name: "no-shell-in-prod"
spec:
  kprobes:
  - call: "security_bprm_creds_from_file"
    syscall: false
    args:
    - index: 0
      type: "linux_binprm"
    selectors:
    - matchBinaries:
      - operator: "In"
        values: ["/bin/sh", "/bin/bash"]
      matchActions:
      - action: Sigkill
```

The agent loads an eBPF program that kills any process in the selected
pods that `exec`s a shell. No sidecar, no audit-log scraping — the kernel
refuses the syscall.

## 3. Other Kubernetes-native eBPF projects

| Project | What it does | Hook(s) |
|---------|--------------|---------|
| **Pixie** | Auto-instrumented observability (HTTP, DNS, MySQL, ...) | uprobes, kprobes |
| **Parca** | Continuous profiling via stack-trace sampling | perf_event |
| **Calico eBPF** | Alternative to the iptables-based dataplane | TC, XDP |
| **Inspektor Gadget** | "kubectl trace" — run bpftrace-style tools on pods | various |
| **Falco (modern driver)** | Runtime security similar to Tetragon | tracepoints, LSM |
| **KubeArmor** | Workload-level security policies | LSM, kprobe |

## 4. How Kind fits in

[Kind](https://kind.sigs.k8s.io/) (Kubernetes-in-Docker) runs cluster nodes
as **containers on your host's kernel**. That means:

- Your host's kernel version is what your eBPF programs see.
- eBPF features you need on the node (BTF, kprobes, LSM) must be enabled
  in the host kernel.
- Running eBPF tools inside a Kind node works as long as the node
  container is privileged and `/sys/kernel/debug`, `/sys/fs/bpf`,
  `/proc` are accessible.

We configure Kind in [`cluster/kind-config.yaml`](../cluster/kind-config.yaml)
with `privileged: true` on the control-plane and worker nodes, mount
`/sys/kernel/debug`, and label them for Cilium.

### Caveats on macOS / WSL

- macOS: Kind runs in Docker Desktop's Linux VM. That VM's kernel has
  BTF and modern eBPF since 2022; bpftrace and Cilium work. XDP *native*
  mode does not (the virtual NIC doesn't support it); we fall back to
  **generic** XDP which is fine for learning.
- WSL2: similar story, Microsoft's kernel has BTF in recent versions.

You will find capability probes in [`cluster/probe.sh`](../cluster/probe.sh)
that diagnose your environment before each lab.

---

## Check your understanding

1. Name two concrete reasons Cilium's service routing scales better than
   iptables-based kube-proxy.
2. What hook point does Tetragon use to *prevent* a shell exec (not just
   log it)?
3. Why might native XDP be unavailable under Kind on your laptop, and
   what's the fallback?

➡ Next: [Performance & Safety](./09-performance-and-safety.md)
