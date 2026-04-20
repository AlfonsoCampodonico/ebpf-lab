# Lab 02 — kprobes & Syscall Latency

**Concepts:** kprobe vs. kretprobe, measuring function latency with eBPF,
when to prefer kprobes over tracepoints.
**Estimated time:** 2 hours.
**Prerequisite reading:** [docs/02-architecture.md](../../docs/02-architecture.md),
[docs/03-program-types.md](../../docs/03-program-types.md).

## Story

A database is mysteriously slow for 30-second windows a few times per
hour. Application metrics blame "storage". The ops team suspects disk, the
storage team suspects the application. You suspect **the kernel's own
file-read path is stalling**, and you want a histogram of `vfs_read`
latency to prove it.

Tracepoints cover syscall entry/exit, but the interesting code path lives
*inside* the VFS layer between them. You need a **kprobe** (on function
entry) paired with a **kretprobe** (on return) to measure.

## Background

- A `kprobe` attaches to an **arbitrary kernel function entry**.
  You get `struct pt_regs *` (the CPU registers at call time).
- A `kretprobe` attaches to the **return** of the same function and
  gives you the return value.
- Paired, they let you compute `latency = exit_ts - entry_ts` per call.
- Unlike tracepoints, kprobes target **unstable** internals. A kernel
  upgrade can inline a function out of existence. This is a deliberate
  trade-off — you get access to anywhere in the kernel, at the cost of
  your probe being fragile.

## Challenge

Write a bpftrace script **`challenge/vfs-read-latency.bt`** that:

1. Attaches a `kprobe` to `vfs_read`, storing the start timestamp per
   thread in a map.
2. Attaches a `kretprobe` to `vfs_read`, computing the elapsed time.
3. Records the elapsed time in a **log-scaled histogram** (`hist()`).
4. On `END`, prints the histogram and the top-10 `comm`s by count.

Run it against the provided `io-pressure` workload:

```bash
kubectl apply -f manifests/io-pressure.yaml
```

You should see a bimodal distribution: most reads <10 µs, some in the
>1 ms bucket.

> **Question.** Why per-thread (`tid`) rather than per-process (`pid`)?

## A libbpf version (stretch)

Re-implement the same thing in libbpf C + a tiny userspace Go loader in
[`stretch/`](./stretch/). Use `cilium/ebpf` with `bpf2go`. You'll learn:

- How to declare a `HASH` map from C.
- How the skeleton pattern works.
- Why `__always_inline` matters on hot paths.

This isn't graded by `verify.sh`; your TA will pair with you on it.

## Verify

```bash
make verify LAB=02
```

## Next

[`../lab-03-tracepoints/README.md`](../lab-03-tracepoints/README.md)
