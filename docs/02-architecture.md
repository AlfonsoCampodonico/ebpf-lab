# 02 — eBPF Architecture

How does a line of C that you wrote actually end up executing inside the
kernel? This doc traces the full lifecycle.

## 1. The virtual machine

eBPF is a **register-based VM** with a fixed, RISC-like ISA:

- **11 registers**, 64-bit each:
  - `R0`: return value from helpers / program
  - `R1`–`R5`: function arguments (first arg in `R1`)
  - `R6`–`R9`: callee-saved scratch
  - `R10`: read-only frame pointer
- **Stack**: exactly **512 bytes**, no more.
- **Instruction format**: 64-bit encoding with opcode, dst, src, offset, imm.
- **~100 instructions**: ALU ops, loads/stores, jumps, calls.

This ISA is deliberately tiny. That's the point — it's small enough that a
verifier can reason about every program statically.

## 2. The toolchain

```
           ┌──────────────┐
  *.c ───▶│  clang -O2   │───▶  *.o  (ELF with BPF bytecode + BTF)
           │  -target bpf │
           └──────────────┘
                                     ▲
                                     │
                                     │ loaded via libbpf / cilium-ebpf
                                     │ → bpf(BPF_PROG_LOAD) syscall
                                     │
                                     ▼
           ┌─────────────────────────────────────────┐
           │             kernel                       │
           │  ┌──────────┐   ┌──────────┐            │
           │  │ verifier │─▶│   JIT    │─▶ native   │
           │  └──────────┘   └──────────┘            │
           └─────────────────────────────────────────┘
```

**Clang** is the reference front-end; it has a `bpf` backend target. You can
also use `rustc` via [Aya](https://aya-rs.dev/) or generate BPF bytecode by
hand (nobody does this outside compiler research).

## 3. Program lifecycle

1. **Compile.** `clang -O2 -target bpf -c prog.c -o prog.o`. The output is
   an ELF object containing one or more BPF programs, maybe embedded BTF,
   and relocations that tell the loader about maps.
2. **Load.** User space calls the [`bpf(2)`](https://man7.org/linux/man-pages/man2/bpf.2.html)
   syscall with `BPF_PROG_LOAD`. The kernel:
   - Allocates maps (`BPF_MAP_CREATE`).
   - Rewrites map references inside the program (relocations).
   - Hands the bytecode to the verifier.
3. **Verify.** The verifier walks *every possible execution path*:
   - No unbounded loops (bounded loops added in 5.3).
   - No out-of-bounds stack or map access.
   - Pointers are tagged (packet pointer, map value, stack, ...) and only
     used in legal ways.
   - No uninitialized reads.
   - Total instructions < 1M (with `BPF_F_SLEEPABLE`) or 4096 (classic).
   - If any path violates a rule, `bpf()` returns `-EINVAL` and the
     program does not load. This is *the* safety property.
4. **JIT.** On architectures with a JIT (x86_64, arm64, s390x, ppc64, ...),
   BPF bytecode is translated 1:1 to native instructions. Without JIT, it's
   interpreted — still safe, just slower.
5. **Attach.** A second `bpf()` call attaches the loaded program to a hook
   (a kprobe, an XDP interface, a cgroup, ...). From this moment on, every
   time the hook fires, your program runs.
6. **Pin (optional).** Programs and maps can be *pinned* to
   `/sys/fs/bpf/...`, surviving the process that loaded them.
7. **Detach / unload.** When the last reference drops (last fd closed,
   last pin removed, last attachment detached), the kernel reclaims
   resources.

## 4. The verifier in a little more depth

The verifier is the single most important component and also the one
students struggle with most. Key things it does:

- **Control-flow analysis.** Builds a DAG of basic blocks and checks that
  every path terminates. Loops must have a *bound* the verifier can prove.
- **Register tracking.** Every register at every PC has a known **type**
  (`SCALAR_VALUE`, `PTR_TO_CTX`, `PTR_TO_MAP_VALUE`, `PTR_TO_PACKET`, ...)
  and, for scalars, a **value range**. This is how it catches out-of-bounds
  array access.
- **Liveness.** If you read from a register that wasn't written on some
  path, rejected.
- **Helper signatures.** Every helper function has a declared signature
  (arg types, return type). The verifier enforces it.

The practical consequence: when the verifier rejects your program with
*"math between map_value pointer and register with unbounded min value"*,
it's telling you it cannot prove your pointer arithmetic is in bounds. You
fix this by **explicitly bounding** the scalar (e.g. `idx &= 0xff;` for a
map of size 256).

We dedicate [Doc 06](./06-verifier.md) to this.

## 5. Program vs. map

- A **program** is ephemeral code attached to an event.
- A **map** is a kernel-managed data structure (hash table, array, ring
  buffer, ...) shared between:
  - user space (via `bpf(BPF_MAP_LOOKUP_ELEM/UPDATE_ELEM/...)`),
  - other eBPF programs, and
  - itself across invocations.

Without maps, a program forgets everything between invocations. Maps are
how you accumulate state. We cover them in [Doc 04](./04-maps.md).

## 6. Where does a program run?

Each program type can only attach to certain hooks, and has access to a
program-type-specific **context** (`ctx` argument):

| Program type | Hook | `ctx` is a... |
|-------------|------|---------------|
| `KPROBE` | Any kernel function entry | `struct pt_regs*` (saved registers) |
| `TRACEPOINT` | Stable kernel tracepoint | Auto-generated struct per tracepoint |
| `XDP` | NIC driver receive path | `struct xdp_md*` (packet pointers) |
| `SCHED_CLS` (TC) | qdisc ingress/egress | `struct __sk_buff*` |
| `SOCK_OPS` | TCP state transitions | `struct bpf_sock_ops*` |
| `LSM` | Linux Security Module hooks | LSM-hook-specific args |
| `CGROUP_SKB` | Per-cgroup packet | `struct __sk_buff*` |

We cover the full zoo in [Doc 03](./03-program-types.md).

---

## Check your understanding

1. What does the verifier check, specifically, that a C compiler for user
   space does not?
2. Why is a 512-byte stack sufficient for most programs? When would it hurt?
3. What is the difference between *loading*, *attaching*, and *pinning* an
   eBPF program?
4. You write a program that reads index `i` from an array of size 256. The
   verifier rejects it. What's the minimum change that makes it accept?

➡ Next: [Program Types](./03-program-types.md)
