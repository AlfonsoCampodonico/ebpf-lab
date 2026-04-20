# Lab 08 — Tetragon: Runtime Security

**Concepts:** `TracingPolicy` CRDs, selector-based enforcement, killing a
process from the kernel.
**Estimated time:** 3 hours.
**Prereq:** Lab 07 completed (cluster running Cilium + Tetragon
co-installed).

## Story

An ops team has decided: **no interactive shells should ever run inside
pods in the `production` namespace**. If someone `kubectl exec`s a shell,
the process must die before it can run a single command.

This is not something you can do reactively from user space (`kubectl
logs | grep` is minutes too late). You can do it from the kernel in
microseconds — Tetragon attaches an eBPF LSM program and returns `-EPERM`
from inside the syscall path.

## Step 1 — Install Tetragon

```bash
helm repo add cilium https://helm.cilium.io/
helm install tetragon cilium/tetragon \
  -n kube-system \
  --version 1.1.2 \
  --set tetragon.enableProcessCred=true
kubectl -n kube-system rollout status ds/tetragon --timeout=3m
```

Install the CLI for the friendliest experience:

```bash
go install github.com/cilium/tetragon/cmd/tetra@latest
```

## Step 2 — Create the "production" namespace and a victim pod

```bash
kubectl apply -f manifests/
kubectl -n production wait --for=condition=Ready pod/webserver --timeout=60s
```

## Step 3 — Observe, first

Stream live process events:

```bash
# from your host
kubectl -n kube-system exec ds/tetragon -c tetragon -- tetra getevents -o compact
```

In another terminal, exec a shell in `webserver` and run commands:

```bash
kubectl -n production exec -it webserver -- /bin/sh
# / # ls /etc/passwd
```

You should see `process_exec` events naming `sh`, `ls`, etc.

## Step 4 — Challenge: enforce

Write `challenge/no-shell.yaml`:

- A `TracingPolicyNamespaced` in the `production` namespace.
- Hooks `security_bprm_creds_from_file` or
  `tracepoint:syscalls:sys_enter_execve`.
- Matches binaries in `["/bin/sh", "/bin/bash", "/usr/bin/sh",
  "/usr/bin/bash", "/bin/ash"]`.
- Action: `Sigkill`.

Apply:

```bash
kubectl apply -f challenge/no-shell.yaml
```

Verify manually:

```bash
kubectl -n production exec -it webserver -- /bin/sh
# should be terminated immediately with "exec: ...: killed"
```

## Verify

```bash
make verify LAB=08
```

## Next

[`../lab-09-capstone/README.md`](../lab-09-capstone/README.md)
