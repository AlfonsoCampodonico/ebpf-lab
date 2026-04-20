# 03 — Program Types

A program type determines three things:
1. **Where** the program can attach (which hooks).
2. **What context** the program receives.
3. **Which helpers** the verifier will allow it to call.

Picking the right type is the first question when solving any eBPF problem.
This doc catalogues the important ones.

## Tracing family

### `BPF_PROG_TYPE_KPROBE`

- **Attaches to:** any exported kernel function, at entry (`kprobe`) or
  return (`kretprobe`).
- **Context:** `struct pt_regs*` — CPU registers at the moment of the hook.
- **Use:** ad-hoc kernel tracing, e.g. "when did `tcp_sendmsg` return
  non-zero?"
- **Caveat:** function names are **not a stable ABI**. A kernel upgrade can
  rename or inline away your probe target.

### `BPF_PROG_TYPE_TRACEPOINT`

- **Attaches to:** static tracepoints (`/sys/kernel/debug/tracing/events/...`).
- **Context:** tracepoint-specific struct with named fields.
- **Use:** **prefer this over kprobes when a tracepoint exists** — it's a
  stable ABI. Syscall entry/exit tracepoints (`syscalls:sys_enter_*`) are
  the workhorse.

### `BPF_PROG_TYPE_RAW_TRACEPOINT` / `BPF_PROG_TYPE_TRACING` (fentry/fexit)

- Lower-overhead variants of kprobes/tracepoints (Linux 5.5+).
- `fentry`/`fexit` use BPF trampolines and are ~10× faster than kprobes.

### `BPF_PROG_TYPE_PERF_EVENT`

- **Attaches to:** perf events (hardware counters, sampling).
- **Use:** CPU profiling, "who burns the most cycles".

### `BPF_PROG_TYPE_USDT` (via `uprobe`)

- **Attaches to:** User Statically-Defined Tracepoints inside a binary
  (PostgreSQL, Node.js, Python, ...).
- **Use:** trace into user-space applications without re-compiling them.

## Networking family

### `BPF_PROG_TYPE_XDP`

- **Attaches to:** a NIC's receive path, *before* `sk_buff` allocation.
- **Context:** `struct xdp_md*` with `data` / `data_end` pointers.
- **Return values:** `XDP_PASS`, `XDP_DROP`, `XDP_TX`, `XDP_REDIRECT`,
  `XDP_ABORTED`.
- **Use:** absolute highest-performance packet handling. DDoS drop, L4 LB.
- **Caveat:** you only see raw Ethernet frames; TCP state does not exist
  yet.

### `BPF_PROG_TYPE_SCHED_CLS` / `BPF_PROG_TYPE_SCHED_ACT` (TC)

- **Attaches to:** qdisc ingress or egress.
- **Context:** `struct __sk_buff*` — the kernel packet with full metadata.
- **Use:** policy, shaping, service mesh dataplanes. Slightly slower than
  XDP but richer.

### `BPF_PROG_TYPE_SOCK_OPS`

- **Attaches to:** a cgroup, fires on TCP state transitions.
- **Use:** tune TCP per-connection (BBR init, rcvbuf), collect per-socket
  metrics.

### `BPF_PROG_TYPE_CGROUP_SKB` / `CGROUP_SOCK_ADDR`

- **Attaches to:** a cgroup v2 directory.
- **Use:** enforce network policy per pod (Cilium uses these heavily).
- Example: rewrite `connect(8.8.8.8:53)` to `connect(coredns_clusterip:53)`.

### `BPF_PROG_TYPE_SK_SKB` / `SK_MSG`

- **Attaches to:** sockmap / sockhash.
- **Use:** fast-path socket-to-socket splicing, L7 load balancing.

## Security family

### `BPF_PROG_TYPE_LSM`

- **Attaches to:** any LSM hook (`file_open`, `bprm_check_security`, ...).
- **Return value:** 0 to allow, negative errno to deny.
- **Use:** enforce policy with full kernel context. Tetragon uses this.

### `BPF_PROG_TYPE_CGROUP_DEVICE`

- Whitelists device access per cgroup.

### `Seccomp-BPF` (*classic* BPF, not eBPF — different type)

- Restricts syscalls a process may make. Used by container runtimes.

## Others you'll hear about

- `BPF_PROG_TYPE_STRUCT_OPS` — implement *kernel* interfaces from eBPF
  (e.g. TCP congestion control, CPU schedulers via `sched_ext`).
- `BPF_PROG_TYPE_SK_LOOKUP` — influence which socket receives a new
  connection.
- `BPF_PROG_TYPE_SOCKET_FILTER` — the original, classic-BPF-compatible
  type. Rarely used in new code.

---

## How to choose

| You want to... | Program type |
|----------------|--------------|
| Observe a specific syscall | `TRACEPOINT` (syscalls/sys_enter_*) |
| Observe a kernel internal function | `KPROBE` or `fentry` |
| Profile CPU usage | `PERF_EVENT` |
| Drop bad packets at 40 Gbps | `XDP` |
| Shape/classify packets per container | `SCHED_CLS` (TC) |
| Enforce "pod X cannot call pod Y" | `CGROUP_SKB` + maps |
| Block `execve("/bin/sh")` from a container | `LSM` |
| Implement a new CPU scheduler | `STRUCT_OPS` + `sched_ext` |

---

## Check your understanding

1. Why is a `TRACEPOINT` usually preferable to a `KPROBE` for the same
   event?
2. Give a scenario where `XDP` is the wrong choice and TC is right.
3. What's the difference between a `KPROBE` and an `LSM` program, given
   both run on a kernel function entry?

➡ Next: [Maps](./04-maps.md)
