# Hints — Lab 02

## Hint 1 — Matching entry to exit

Store the entry timestamp in a map keyed by `tid`; delete it on exit.
This is the "Flyweight" pattern of eBPF tracing.

## Hint 2 — Histograms

bpftrace's `hist(x)` produces a power-of-two log histogram. Assign
`@h = hist(x)` as many times as you like; it accumulates.

## Hint 3 — Filtering on the retprobe

Use a predicate to skip exits whose entries were never recorded:

```bpftrace
kretprobe:vfs_read /@start[tid]/ { ... }
```

## Full solution in [SOLUTION.md](./SOLUTION.md)
