# Solution — Lab 07

See [`solution/policy.yaml`](./solution/policy.yaml).

## How Cilium compiles this policy

1. **Identities.** For every unique label set in the cluster, Cilium
   assigns a 24-bit numeric **security identity**. `app=frontend` →
   `12345`, `app=api` → `12346`, etc. Identities are stored in a KV
   store (etcd or the k8s API in kind).
2. **Policy map.** Each endpoint has a per-pod BPF map
   `cilium_policy_<id>` with entries keyed by
   `(identity, port, protocol, direction)` and a value indicating
   allow/deny + L7 proxy port. Apply your YAML → this map is populated.
3. **Datapath lookup.** When a packet enters the TC hook of a pod's
   veth, Cilium's program:
   - Derives the **remote identity** from the source IP (via
     `cilium_ipcache` map).
   - Does one hash lookup in `cilium_policy_<id>` for
     `(remote_identity, L4)`.
   - If not allowed, drops (increments a drop counter map).

This is why Cilium scales O(1) per packet, not O(rules). Go read the
ipcache and policy maps:

```bash
cilium bpf ipcache list
cilium bpf policy get --all
```

## L7 DNS

The `rules: dns: matchPattern: "*"` block turns on Cilium's **L7 DNS
proxy**: DNS packets are redirected to a per-endpoint listener, which
parses queries, rewrites with short TTLs, and feeds learned FQDNs back
into `toFQDNs`-capable policies. That is its own multi-hour lab.

## Hubble

If you installed Hubble, `hubble observe --from-pod frontend` shows
L3/L4/L7 flow data pulled from eBPF ring buffers attached to each
endpoint.
