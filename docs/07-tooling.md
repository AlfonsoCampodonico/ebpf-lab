# 07 — Tooling

A tour of the tools this course uses, roughly in the order you'll meet them.

## bpftrace — the scripting language

Best for one-liners and prototypes. Think `awk` for the kernel.

```bash
# Count each syscall by process name
bpftrace -e 'tracepoint:raw_syscalls:sys_enter { @[comm] = count(); }'

# Histogram read() sizes
bpftrace -e 'tracepoint:syscalls:sys_enter_read { @ = hist(args->count); }'
```

**Pros:** fast feedback loop, built-in aggregations (`count`, `hist`,
`lhist`, `sum`, `avg`), pretty output.
**Cons:** not suitable for long-running services; no access to advanced
helpers; limited CO-RE.

Install: `apt install bpftrace` / `brew install bpftrace` (Linux only at
runtime, but the syntax lives on Mac).

## BCC — the Python/Lua front-end

A toolbox of ~150 ready-to-run tools: `execsnoop`, `opensnoop`,
`tcpconnect`, `biolatency`, `cachestat`, ...

```bash
sudo /usr/share/bcc/tools/execsnoop
sudo /usr/share/bcc/tools/tcpconnect -P
```

For writing your own: BCC compiles C-in-a-Python-string at load time. It
works but is heavy (ships Clang). In 2020+ the recommendation is to prefer
**libbpf-based** tools (see `bcc/libbpf-tools/`), which are static
binaries with CO-RE.

## libbpf + skeletons — the production path

The kernel-maintained C library for loading BPF programs. Workflow:

```bash
clang -O2 -g -target bpf -c prog.bpf.c -o prog.bpf.o
bpftool gen skeleton prog.bpf.o > prog.skel.h
gcc loader.c -lbpf -o loader
```

`prog.skel.h` gives you typed struct accessors, automatic map lookups, and
deterministic load/attach/detach helpers. This is how Tetragon, Cilium,
Parca, Pixie, and most serious eBPF projects are built.

## cilium/ebpf — the Go library

Pure-Go. No libbpf, no cgo. Ships with `bpf2go` which generates Go
bindings from your `*.bpf.c`. Used by Cilium itself.

```go
//go:generate go run github.com/cilium/ebpf/cmd/bpf2go -target amd64 bpf prog.c

type bpfObjects struct { ... }  // generated

objs := &bpfObjects{}
loadBpfObjects(objs, nil)
link.Kprobe("do_sys_openat2", objs.OnOpen, nil)
```

## Aya — the Rust library

Like `cilium/ebpf` but for Rust, with a macro DSL that lets you write both
the userspace loader and the BPF program in one workspace. If your course
prefers Rust, swap it in in Lab 04.

## bpftool — the Swiss army knife

Introspect anything about BPF on your host:

```bash
bpftool prog list                  # all loaded programs
bpftool prog show id 42 --pretty   # details incl. bytecode
bpftool map list
bpftool map dump id 7
bpftool map dump name my_counts
bpftool btf dump file /sys/kernel/btf/vmlinux format c > vmlinux.h
bpftool feature probe               # what does this kernel support?
bpftool prog profile id 42 duration 5 cycles instructions  # perf counters
```

Install as part of the kernel tree or via `apt install linux-tools-common`.

## bpftop — `top` for BPF programs

Real-time CPU usage and invocation count per program. Handy to find the
expensive tracer.

## tracefs & perf

Old-school, pre-eBPF, still useful:

- `/sys/kernel/debug/tracing/` exposes tracepoints, kprobes, trace buffers.
- `perf record/report` samples CPU and profiles.
- `perf trace` is like `strace` but uses perf events (less overhead).

---

## What we use in this course

| Lab | Primary tool |
|-----|--------------|
| 01 | `bpftrace` |
| 02 | `bpftrace` + `bpftool` |
| 03 | `bpftrace`, then libbpf skeleton |
| 04–06 | libbpf + C, skeleton headers |
| 07 | Cilium CLI, Helm |
| 08 | Tetragon CLI, `tracing-policy` CRDs |
| 09 | Student's choice |

➡ Next: [eBPF in Kubernetes](./08-ebpf-in-kubernetes.md)
