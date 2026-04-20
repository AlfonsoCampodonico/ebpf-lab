# Lab 01 — Hello eBPF

**Concepts:** tracepoints, bpftrace DSL, the observation model.
**Estimated time:** 1 hour.
**Prerequisite reading:** [docs/01-introduction.md](../../docs/01-introduction.md),
[docs/07-tooling.md](../../docs/07-tooling.md).

## Story

You are a new SRE on an incident channel. A service that "sometimes forks
a sub-process" is being blamed for a production outage, but nobody can
pin down which binary it's running, which user it's running as, or how
often. Your mission: write a one-line eBPF program that answers all
three questions, live.

## Background (skim before starting)

Every process creation on Linux eventually calls the `execve(2)` syscall.
The kernel exposes a **tracepoint** — a stable, versioned event — each
time a syscall is entered:

```
tracepoint:syscalls:sys_enter_execve
```

`bpftrace` lets you attach a program to that tracepoint in one line. The
program runs inside the kernel, gets the args, prints them, and that's it.
No kernel module, no recompile, no code to ship to the host.

## Part 1 — Run the stock tool

1. Bring up the cluster if you haven't:

   ```bash
   make cluster-up
   ```

2. Deploy the lab's **"noisy"** workload — a pod that periodically execs
   `/bin/ls`, `/usr/bin/whoami`, and `/usr/bin/date`:

   ```bash
   kubectl apply -f manifests/noisy.yaml
   kubectl -n ebpf-lab wait --for=condition=Ready pod/noisy --timeout=60s
   ```

3. In a second terminal, enter the worker node where the pod landed and
   run `bpftrace`:

   ```bash
   NODE=$(kubectl get pod -n ebpf-lab noisy -o jsonpath='{.spec.nodeName}')
   docker exec -it "${NODE}" bash
   # inside the node:
   apt-get update -qq && apt-get install -y -qq bpftrace   # one-time
   bpftrace -e 'tracepoint:syscalls:sys_enter_execve { printf("%d %s\n", pid, comm); }'
   ```

   You should see events scrolling by as the noisy pod execs things.

   > **Question 1.** Why are you seeing events from *every* process on
   > the node, not just the noisy pod? What would you need to change to
   > see only the pod's events?

## Part 2 — The challenge

Write a bpftrace script **`challenge/trace-execs.bt`** that, whenever any
process calls `execve`:

1. Prints a single line with:
   - the PID,
   - the UID (hint: see `uid`),
   - the parent PID (`ppid`),
   - the program name (`comm`),
   - the **first argument to execve** (the path being executed).
2. Keeps a running count of exec'd paths in a map called `@by_path`.
3. When the script is killed (Ctrl-C), prints the top-10 most-exec'd
   paths.

### Expected output shape

```
PID    UID   PPID   COMM       PATH
8123   0     8100   runc       /usr/sbin/apt-get
8124   0     8123   apt-get    /usr/bin/apt-get
...
^C

@by_path:
  /usr/bin/date      17
  /bin/ls            17
  /usr/bin/whoami    17
  /bin/sh             8
  ...
```

A skeleton with `TODO` comments is in
[`challenge/trace-execs.bt`](./challenge/trace-execs.bt).

## Part 3 — Reflection

Open [`REFLECTION.md`](./REFLECTION.md) and answer the questions. Your
TA will skim it during the oral check-off.

## Verify

```bash
make verify LAB=01
```

The verifier deploys a deterministic exec generator, runs your script
under a timeout, and checks that the output format matches the spec.

## Next

When this verifier passes, move to
[`../lab-02-kprobes/README.md`](../lab-02-kprobes/README.md).

If you're stuck, open [`HINTS.md`](./HINTS.md) — it has three progressive
hints before the full solution.
