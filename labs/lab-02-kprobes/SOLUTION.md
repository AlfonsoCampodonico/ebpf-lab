# Solution — Lab 02

See [`solution/vfs-read-latency.bt`](./solution/vfs-read-latency.bt).

## Why `tid` not `pid`?

`vfs_read` runs in the context of a single thread. A multi-threaded
process may have N threads reading concurrently; if you key `@start` by
PID (tgid), the second thread to enter will overwrite the first's
timestamp and you'll measure bogus latencies for both.

In bpftrace, `pid` is actually the kernel's `tgid` (thread-group id) and
`tid` is the kernel's `pid` (thread id). Name your keys carefully.

## Tail of explanation

The `/@start[tid]/` filter on the kretprobe is important. If the kprobe
didn't fire (e.g. attached after the call began, or dropped), we'd read
zero for `@start[tid]` and emit a nonsense enormous latency.

## Kprobes vs. fentry

On kernels 5.5+, `kfunc:vfs_read` / `kretfunc:vfs_read` (or
`fentry`/`fexit` from C) are ~10× cheaper than the equivalent kprobe
thanks to BPF trampolines. Use them when available.
