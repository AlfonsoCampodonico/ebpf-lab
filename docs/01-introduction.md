# 01 — What is eBPF?

> **eBPF** (extended Berkeley Packet Filter) is a technology that lets you
> run sandboxed programs inside the Linux kernel, safely, without recompiling
> the kernel or loading a kernel module.

If you have written a Kubernetes operator, you extended a userspace API
server. eBPF lets you extend the **kernel itself** the same way: by running
small, verified programs at well-defined hook points.

## 1. A 30-second history

- **1992 — BPF (the "classic" one).** Steven McCanne and Van Jacobson at
  Lawrence Berkeley Labs designed a tiny in-kernel VM to run packet filters
  for `tcpdump`. It could decide "accept or drop" very fast, without
  copying every packet to user space.
- **2014 — eBPF.** Alexei Starovoitov generalized BPF into a modern 64-bit
  RISC-like VM with 11 registers, richer instructions, and a **verifier**
  that proves a program is safe *before* it runs. It stopped being "just
  for packet filters": you could attach programs to syscalls, scheduler
  events, cgroups, and more.
- **2018+ — Production eBPF.** Facebook uses eBPF for its L4 load balancer
  (Katran). Cilium replaces kube-proxy with eBPF. Netflix, Cloudflare, and
  Google use it for observability and DDoS mitigation. The Linux kernel
  gains BTF (BPF Type Format) for portable programs.

## 2. Why does eBPF exist?

**The kernel is a monolith.** To add a feature — a new network protocol, a
security hook, a tracing probe — you historically had three bad options:

1. **Patch the upstream kernel.** Takes years. Requires community consensus.
2. **Ship a kernel module.** Risky (a bad pointer dereference panics the
   host), distro-specific, and signing/key-management is painful.
3. **Do it in user space.** Paying the syscall/context-switch cost for every
   event is prohibitive at Gbps or MHz.

eBPF gives you a **fourth** option: write a small program in a restricted
subset of C (or Rust, via Aya), the kernel verifier proves it cannot crash,
cannot loop forever, and cannot read arbitrary memory, and then the JIT
compiles it to native code. You get near-native performance and the safety
of a managed runtime.

## 3. What can you actually do with it?

Roughly four big buckets:

### (a) Observability & tracing

Hook any kernel function, syscall, or tracepoint to answer questions like:

- Which processes opened which files in the last 10 seconds?
- What is the p99 latency of every `read()` call, grouped by disk?
- How many TCP retransmits per socket?

Tools: `bpftrace`, `bcc`, `Pixie`, `Parca`.

### (b) Networking

Replace or augment the kernel's network stack at **wire speed**:

- **XDP** (eXpress Data Path): programs run at the NIC driver, *before* the
  kernel allocates an `sk_buff`. Great for DDoS drop, L4 load balancing.
- **TC** (Traffic Control): programs run a little later, with full packet
  metadata. Great for policy, shaping, service mesh dataplanes.

Tools: Cilium, Katran, Calico eBPF dataplane.

### (c) Security

- **LSM hooks** let you enforce policy inline with kernel decisions (*"can
  this process open `/etc/shadow`?"*).
- **Seccomp-BPF** restricts the set of syscalls a process may make.
- **Runtime security** like Tetragon or Falco observes kernel events to
  detect suspicious behavior (e.g. a shell spawning from a web server).

### (d) Scheduling & resource control

The newest frontier: `sched_ext` (Linux 6.12+) lets eBPF programs
**implement CPU schedulers**. Cgroup eBPF programs can throttle or
prioritize I/O per container.

## 4. The mental model

```
 user space  │  │ bpftrace / cilium-agent / your Go program
             │  │          │       ▲
             │  │   bpf()  │       │ perf buffer /
             │  │ syscall  │       │ ring buffer /
             │  │          ▼       │ map read
 ─ ─ ─ ─ ─ ─ │  │────────────────────────────────── syscall boundary
             │  │          │
 kernel      │  │   ┌──────┴────────┐
             │  │   │ verifier+JIT │
             │  │   └──────┬────────┘
             │  │          │ attach
             │  │   ┌──────▼────────┐      ┌───────────┐
             │  │   │ eBPF program │ ───▶ │ eBPF map  │
             │  │   └──────┬────────┘      └───────────┘
             │  │          │
             │  │   hook point (kprobe / tracepoint / XDP / ...)
```

The important invariants:

1. **Programs are event-driven.** They run when a hook fires, top-to-bottom,
   no long-running loops.
2. **Maps are the only persistent state.** A program either runs to
   completion using stack memory, or reads/writes a map shared with user
   space and other programs.
3. **The verifier is the referee.** If the verifier refuses your program,
   it literally does not load. No "it crashed in production" — it could not
   have.

## 5. A tiny example

With `bpftrace` (a high-level DSL over eBPF), *"print every process that
runs `execve`"* is one line:

```bash
bpftrace -e 'tracepoint:syscalls:sys_enter_execve { printf("%d %s\n", pid, comm); }'
```

Behind the scenes: `bpftrace` compiles this to eBPF bytecode, the verifier
accepts it, the JIT lowers it to x86/arm64, and every `execve()` anywhere
on the system fires your one-line program inside the kernel. That's eBPF.

## 6. What eBPF is *not*

- **Not a new language.** You write C (or Rust/Go-ish DSLs), then compile
  to BPF bytecode.
- **Not arbitrary code execution in the kernel.** The verifier forbids
  unbounded loops, stack > 512 B, unchecked pointer math, and access to
  arbitrary kernel memory.
- **Not a microkernel.** You cannot replace core kernel subsystems, only
  attach at hooks the kernel explicitly exposes.
- **Not a substitute for eBPF being hard to write.** It's easier than
  kernel modules, but far harder than userspace programs. The labs in this
  course walk you up that curve.

---

## Check your understanding

Before moving on, you should be able to answer:

1. Name three reasons the kernel wouldn't simply expose a "run this C code"
   API, and explain how eBPF addresses each.
2. What is the difference between BPF (classic) and eBPF?
3. Give a concrete example, other than those above, of a question you could
   answer with eBPF tracing that would be expensive with `strace`.

➡ Next: [Architecture](./02-architecture.md)
