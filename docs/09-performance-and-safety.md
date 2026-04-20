# 09 — Performance & Safety

A short note on the engineering trade-offs you'll hit once you deploy eBPF
beyond toy examples.

## 1. Overhead, roughly

| Hook | Cost per invocation |
|------|----------------------|
| `fentry` / `fexit` (BPF trampoline) | ~10 ns |
| `kprobe` / `kretprobe` | ~70–150 ns |
| `tracepoint` | ~30–60 ns |
| `XDP` native | a few ns; bounded by PCIe & cache |
| `TC` | slightly more than XDP, still sub-100 ns |

These are per-event. A kprobe on `ksys_read` on a host doing 1M reads/s
costs ~7–15% of a core. A tracepoint on `sched_switch` at 100k ctx-sw/s is
negligible. **Measure before you deploy.**

Tools: `bpftool prog profile id <id> duration 5 cycles instructions`.

## 2. Common perf foot-guns

- **Map contention.** A global `HASH` read+write on every packet on 64
  CPUs → the map spinlock dominates. Use `PERCPU_HASH`/`PERCPU_ARRAY`.
- **`bpf_trace_printk`** takes a global lock to write to a ring buffer.
  Never ship it; use `bpf_ringbuf_output` for events.
- **Copying large structs to user space.** Emit small event records
  (pid, ts, u64 key) and let user space look up the rest via `/proc`.
- **Too-large maps.** A 1 M-entry `PERCPU_ARRAY` with 256-byte values on
  64 CPUs is 16 GiB of pinned kernel memory. Check with
  `bpftool map show`.
- **Deep tail-call chains.** The tail-call limit is 33; each call costs
  ~20 ns of trampoline overhead.

## 3. Safety properties, revisited

Even with the verifier, you can:

- **Slow down the system.** A long kprobe chain on `__schedule` makes
  every context switch 1 µs slower. System still boots, but is miserable.
- **Fill a disk.** `bpf_trace_printk` into `/sys/kernel/debug/tracing/trace`
  with no rotation fills memory.
- **Leak maps.** Pinned maps outlive loaders. Stale pins accumulate
  kernel memory until reboot or `rm /sys/fs/bpf/<name>`.
- **Reveal information.** Your program can read `task_struct`, so any
  unprivileged user who can load BPF could dump secrets. Hence:
  loading BPF requires `CAP_BPF` + `CAP_PERFMON` (or `CAP_NET_ADMIN` for
  networking programs), and in practice most distros still require
  `CAP_SYS_ADMIN`.

## 4. Observability best practices

- Ship events on a `RINGBUF`, not `trace_pipe`.
- Use **per-CPU histograms** for latency distributions.
- Tag events with `bpf_get_smp_processor_id()` so you can detect skew.
- Record a **drop counter** map; increment it when the ring buffer is
  full. Otherwise you silently lose events.

## 5. Security best practices for platform operators

- **Pin `/sys/fs/bpf`** read-only where possible; treat loaded programs
  like root-equivalent code.
- **Sign** BPF objects in your CI and verify signatures at load time
  (BPF program signatures landed in 6.8).
- **Restrict `bpf()`** via `sysctl kernel.unprivileged_bpf_disabled=1`
  (default on most modern distros).
- **Audit** `bpf_prog_load` syscalls; Tetragon can do this.

---

## You're done with the theory track

Now turn to [`../labs/lab-01-hello-ebpf/README.md`](../labs/lab-01-hello-ebpf/README.md)
and write your first program.
