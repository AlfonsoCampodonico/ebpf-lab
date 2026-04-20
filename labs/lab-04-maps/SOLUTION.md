# Solution — Lab 04

Full working code is in `./solution/`. Build with `make build` in that
directory.

## Design notes

### Why PERCPU_HASH?

On a 4-CPU kind worker with a busy node (thousands of execs/s), a global
`HASH` serialises writes through a spinlock. Per-CPU hashes have
zero cross-CPU traffic on write. The trade-off: reads from user space
require iterating all CPUs and summing — we did that in `printTop5`.

### Why ringbuf over perf buffer?

- One global buffer instead of one per CPU.
- `bpf_ringbuf_reserve` returns a *typed pointer* into kernel memory;
  you fill it in place and commit. No copy.
- Single-producer-multi-consumer friendly; Go's `ringbuf.NewReader`
  handles epoll for you.

### The skeleton pattern

`bpf2go` reads `execlog.bpf.o` and produces:

- `bpfObjects` — a struct with exported fields for every map (`Counts`,
  `Events`) and program (`HandleExecve`).
- `loadBpfObjects()` — parses the embedded ELF, creates maps, verifies
  and loads programs.
- `(*bpfObjects).Close()` — releases everything.

This is the canonical pattern used by Cilium, Tetragon, Parca.

## How the verifier helped you

If you forgot the `if (e) ...` guard around `bpf_ringbuf_reserve`, the
verifier would have rejected the program with
`R0 invalid mem access 'ptr_or_null_'`. It's not complaining about style;
`bpf_ringbuf_reserve` really does return NULL when the buffer is full,
and dereferencing that NULL in the kernel would be a bug.
