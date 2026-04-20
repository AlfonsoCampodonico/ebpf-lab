# 06 — The Verifier

The verifier is the kernel component that decides whether your program is
safe to run. Everything else in eBPF flows from what the verifier will
accept. This doc is a field guide to reading verifier errors.

## 1. What it proves, precisely

For every reachable instruction, on every reachable path:

1. **Termination.** The program will halt within `N` instructions, where
   `N` is bounded (1M since Linux 5.2).
2. **Memory safety.** Every load/store is to a region whose size the
   verifier has proven to cover the access.
3. **Type safety.** Register types (`SCALAR`, `PTR_TO_CTX`,
   `PTR_TO_MAP_VALUE`, `PTR_TO_PACKET`, ...) are used legally — you cannot
   e.g. dereference a scalar as a pointer.
4. **Initialization.** Every read has a corresponding prior write on the
   same path.
5. **Helper contracts.** Arguments to helpers match their declared types
   (e.g. you cannot pass a user pointer where a kernel pointer is
   required).

## 2. How to read errors

When `bpf()` returns `-EINVAL`, the loader prints the verifier log. It's
verbose but mechanical. Example:

```
0: R1=ctx(off=0,imm=0) R10=fp0
0: (bf) r6 = r1
1: R1=ctx(off=0,imm=0) R6=ctx(off=0,imm=0) R10=fp0
1: (b7) r0 = 0
2: R0_w=invP0 R1=ctx(off=0,imm=0) R6=ctx(off=0,imm=0) R10=fp0
2: (18) r1 = 0xffff8881049d6000
4: R0_w=invP0 R1_w=map_ptr(off=0,ks=4,vs=8,imm=0) R6=ctx(off=0,imm=0)
4: (85) call bpf_map_lookup_elem#1
5: R0=map_value_or_null(id=1,off=0,ks=4,vs=8,imm=0) R6=ctx(off=0) R10=fp0
5: (7b) *(u64 *)(r0 +0) = r7
R0 invalid mem access 'map_value_or_null'
```

Reading top to bottom:

- Each line is `PC: (opcode_hex) decoded_insn` followed by
  `Ri=TYPE(...)` register state.
- At line 5 we tried to store through `R0`, which the verifier knows has
  type `map_value_or_null` because `bpf_map_lookup_elem` can return `NULL`.
- Fix: check `if (r0) { ... }` before using it. The verifier will then
  narrow the type on the `true` branch to `map_value`.

## 3. Common rejections and their fixes

### "R0 !read_ok" / invalid mem access

You dereferenced a pointer that could be `NULL`, or whose bounds the
verifier didn't prove.

```c
__u64 *v = bpf_map_lookup_elem(&m, &k);
*v += 1;                // REJECTED
```

Fix:

```c
if (v) *v += 1;         // OK
```

### "invalid bpf_context access"

You read outside the declared `ctx` struct. Check the program type's
`__sk_buff` / `xdp_md` / tracepoint struct for the legal offsets.

### "math between pkt pointer and register with unbounded min value"

You did pointer arithmetic with a value whose range the verifier doesn't
know. The fix is almost always to **mask** with a known bound:

```c
// reject
offset = ntohs(eth->h_proto);
if (data + offset > data_end) ...

// accept
offset &= 0x0fff;       // bound to 4095
if (data + offset > data_end) ...
```

Or to bound-check *before* the arithmetic:

```c
if (data + 14 > data_end) return XDP_DROP;  // now data+14 is a known pointer
```

### "unreachable insn"

Dead code after an unconditional return/tail-call. Harmless — remove it.

### "back-edge from insn ... to ..."

You wrote a loop whose bound the verifier can't prove. Options:

- Use `#pragma unroll` for small loops (≤ 32 iterations).
- Use a bounded `for (i = 0; i < N && i < CAP; i++)` where `CAP` is a
  literal.
- Use `bpf_loop()` (5.17+) — "please run this callback up to N times".

### "stack size XXXX exceeded"

Your local variables plus spilled registers exceed 512 bytes. Move big
buffers into a **per-CPU array map** used as scratch space.

## 4. Debugging tactics

1. **`bpftool prog load prog.o`** loads without attaching and prints the
   verifier log even on success (with `-d`). Invaluable.
2. **`bpf_printk("v=%d\n", v)`** → `cat /sys/kernel/debug/tracing/trace_pipe`.
   Don't ship this in production (it's slow), but it's great for "what
   does this register look like".
3. **Narrow the input.** If the verifier rejects a 200-line program,
   comment out 180 lines until it loads, then bisect.
4. **Read the log bottom-up.** The actual error is at the bottom; the
   preceding lines explain how the verifier got there.

## 5. The verifier is *very* strict on purpose

Every restriction exists because, without it, someone has crashed the
kernel. It is not a bug when your program is rejected — it's the verifier
doing its job. Learning to argue with it productively is a core skill of
eBPF development.

---

## Check your understanding

1. What does `R0 = map_value_or_null` mean after a `bpf_map_lookup_elem` call?
2. Why does the verifier require bounded loops?
3. You need a 4 KiB buffer inside a program. Two viable strategies — what
   are they?

➡ Next: [Tooling](./07-tooling.md)
