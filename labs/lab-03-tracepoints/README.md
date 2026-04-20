# Lab 03 — Tracepoints & Stable ABIs

**Concepts:** static tracepoints, stable kernel ABIs, syscall auditing.
**Estimated time:** 2 hours.
**Prereq:** [docs/03-program-types.md](../../docs/03-program-types.md).

## Motivation

Kprobes let you attach anywhere but break on kernel upgrades. **Tracepoints
are the stable subset**: they are explicit declarations the kernel
maintainers promise not to break. When tooling needs to work across
several kernel versions, tracepoints are the right substrate.

List them:

```bash
sudo find /sys/kernel/debug/tracing/events/ -maxdepth 2 -type d | head -30
```

You'll see categories: `syscalls`, `sched`, `block`, `net`, `tcp`, `xfs`,
`ext4`, `random`, ...

## Story

Security asks for an **audit trail** of every file opened by any process
in the cluster, with the pod identity attached. Classical tools (auditd)
produce gigabytes per hour; the team wants a sampled, filtered stream.

## Challenge

Write `challenge/file-audit.bt` that:

1. Attaches to `tracepoint:syscalls:sys_enter_openat`.
2. For each event, prints `ts_ns pid uid comm fd_flags path`.
3. Filters out noise: skip paths starting with `/proc/`, `/sys/`,
   `/dev/pts/`, and skip `comm` names `bpftrace`, `bash`, `sh`, `kubelet`.
4. Keeps a per-`comm` counter and prints the top-10 on exit.

### Bonus — map pod identity

Write `challenge/pod-audit.sh` that, given a pod name, resolves its
cgroup inode (`stat -c %i /sys/fs/cgroup/.../<pod>/`) and prefilters
events to that cgroup. Use this snippet as a starting point:

```bpftrace
tracepoint:syscalls:sys_enter_openat /cgroup == $1/ { ... }
```

## Verify

```bash
make verify LAB=03
```

## Next

[`../lab-04-maps/README.md`](../lab-04-maps/README.md)
