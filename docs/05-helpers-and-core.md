# 05 — Helpers and CO-RE

## 1. Helpers: the syscall API of eBPF

An eBPF program cannot call arbitrary kernel functions. It can only call
**helpers**: a curated list of kernel functions with stable signatures,
exposed specifically to BPF. Each program type gets access to a subset.

A few you will meet in almost every program:

| Helper | Purpose |
|--------|---------|
| `bpf_get_current_pid_tgid()` | Returns `(tgid << 32) | pid` of the current task |
| `bpf_get_current_uid_gid()` | Same for UID/GID |
| `bpf_get_current_comm(buf, size)` | Copies `task->comm` (the process name) |
| `bpf_ktime_get_ns()` | Monotonic time in ns |
| `bpf_map_lookup_elem` / `update_elem` / `delete_elem` | Map access |
| `bpf_probe_read_kernel(dst, size, src)` | Safely read `size` bytes from a kernel pointer |
| `bpf_probe_read_user(dst, size, src)` | Same, but from user memory |
| `bpf_trace_printk(fmt, ...)` | Debug print to `/sys/kernel/debug/tracing/trace_pipe` |
| `bpf_ringbuf_output(ringbuf, data, size, flags)` | Emit an event |
| `bpf_get_smp_processor_id()` | Current CPU id |
| `bpf_get_stackid` / `bpf_get_stack` | Capture a stack trace |

Networking-specific:

| Helper | Purpose |
|--------|---------|
| `bpf_skb_load_bytes` | Copy bytes out of a `struct __sk_buff` |
| `bpf_xdp_adjust_head` | Grow/shrink the packet from the head |
| `bpf_fib_lookup` | Ask the kernel's FIB "where would this packet route?" |
| `bpf_redirect` / `bpf_redirect_map` | Redirect to another interface |
| `bpf_skb_change_tail` | Grow/shrink the packet at the tail |

Full list is generated from the kernel and is massive; use `bpftool feature
probe` to see what your kernel supports, and refer to
[`include/uapi/linux/bpf.h`](https://github.com/torvalds/linux/blob/master/include/uapi/linux/bpf.h).

## 2. Why you shouldn't dereference kernel pointers directly

A kernel pointer inside an eBPF program cannot be dereferenced directly —
the verifier does not know whether it's valid *at this exact moment*. You
must go through `bpf_probe_read_kernel()` (or, on modern kernels with BTF,
through `BPF_CORE_READ()` macros) which handle page faults gracefully.

Reading user memory is even more dangerous (it may not be paged in), and
again goes through a helper: `bpf_probe_read_user()`.

## 3. CO-RE: Compile Once, Run Everywhere

### The problem

A program that does:

```c
struct task_struct *t = (void *)bpf_get_current_task();
pid_t pid = t->pid;        // offsetof(task_struct, pid) baked in!
```

is broken the instant it runs on a kernel where `offsetof(task_struct, pid)`
differs — which is every kernel build, because `task_struct` is riddled
with `#ifdef`s.

Historical workaround: BCC shipped Clang and **re-compiled the program
against the target kernel's headers at load time**. This works but is slow,
fat (Clang + headers in every container), and fragile.

### The solution: BTF + CO-RE

**BTF** (BPF Type Format) is a compact type description embedded in the
kernel (`/sys/kernel/btf/vmlinux`) since 5.4, and in your BPF program
objects. It tells the loader the full shape of every kernel type.

**CO-RE** uses BTF + relocations produced by Clang:

```c
#include <vmlinux.h>      // auto-generated from /sys/kernel/btf/vmlinux
#include <bpf/bpf_core_read.h>

SEC("kprobe/do_sys_openat2")
int on_openat(struct pt_regs *ctx)
{
    struct task_struct *t = (void *)bpf_get_current_task();
    pid_t pid = BPF_CORE_READ(t, pid);   // <-- the magic
    ...
}
```

`BPF_CORE_READ(t, pid)` expands to code that, at **load time**, is rewritten
by libbpf using the target kernel's BTF. The program binary contains a
relocation saying *"adjust this offset to match the target kernel's
`offsetof(task_struct, pid)`"*. One binary, every kernel.

### Generating `vmlinux.h`

```bash
bpftool btf dump file /sys/kernel/btf/vmlinux format c > vmlinux.h
```

You include `vmlinux.h` and get every kernel type. Don't commit it — it's
huge and kernel-specific; generate it at build time.

## 4. Practical layering

You will see three ergonomic layers in the wild:

1. **Raw libbpf C.** You write `SEC("...")` programs, Clang compiles, libbpf
   loads. This is what Lab 04 onward uses.
2. **Skeletons.** `bpftool gen skeleton prog.bpf.o > prog.skel.h` produces
   a typed C/Go header that makes loading, attaching, and map access type-
   safe. Cilium's [`cilium/ebpf`](https://github.com/cilium/ebpf) library
   provides the Go equivalent.
3. **Aya (Rust).** A pure-Rust loader + macros. No libbpf, no Clang at
   runtime.
4. **Bpftrace.** High-level DSL for one-liners and prototypes. Lab 01 uses
   this.

---

## Check your understanding

1. Why is it unsafe to dereference a kernel pointer inside an eBPF program?
2. What does CO-RE solve that BCC's runtime compilation also solved?
3. What is BTF, concretely — file format, where does it come from?
4. When would you use `bpftrace` vs. libbpf + skeletons?

➡ Next: [The Verifier](./06-verifier.md)
