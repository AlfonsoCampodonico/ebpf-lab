# Solution — Lab 03

See [`solution/file-audit.bt`](./solution/file-audit.bt).

## Discussion

**Why `openat`, not `open`?** On modern Linux, glibc uses `openat(2)` with
`AT_FDCWD` for path-based opens. `open(2)` is a thin wrapper that still
exists but sees much less traffic.

**Why filter in the kernel?** Every event we don't filter becomes a user-
space wakeup. Filtering in the program's predicate (or early `return`)
keeps overhead proportional to *interesting* events, not total events.

**How would you extend this to enforce?** You cannot deny a syscall from
a tracepoint — that's the LSM hook's job (Lab 08). Tracepoints observe.

## Scaling thought experiment

A busy container opens ~500 files/s during startup. On a 100-pod node,
that's 50k events/s. Our eBPF filter cuts this to maybe 5k interesting
events/s, which a Go user-space consumer on a `RINGBUF` handles trivially.
