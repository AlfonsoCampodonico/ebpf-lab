# Lab 04 — eBPF Maps (libbpf + Go)

**Concepts:** `PERCPU_HASH`, `RINGBUF`, CO-RE, the skeleton pattern.
**Estimated time:** 3 hours.
**Prereq:** [docs/04-maps.md](../../docs/04-maps.md),
[docs/05-helpers-and-core.md](../../docs/05-helpers-and-core.md).

## From scripts to programs

Labs 01–03 used `bpftrace` — fantastic for exploration, but you wouldn't
ship it as a service. Now you write **real** eBPF: a C program compiled
with Clang, loaded from a Go userspace agent using `cilium/ebpf`.

## Challenge

Build `execlog`, a minimal agent that:

1. Attaches to `sys_enter_execve`.
2. Records per-process exec counts in a `PERCPU_HASH` keyed by `tgid`.
3. Emits an event record `{pid, uid, ts, comm[16], filename[128]}` on a
   `RINGBUF` for every exec.
4. A Go loader reads the ring buffer and prints one line per event plus,
   every 5 seconds, the top-5 exec'ing PIDs from the hash.

## Directory layout

```
lab-04-maps/
├── challenge/
│   ├── bpf/execlog.bpf.c      <- you write this
│   ├── main.go                <- partially complete, TODOs
│   ├── go.mod
│   └── Makefile
└── solution/                  <- reference
```

## How the build works

```
        clang -target bpf -O2 -g
  bpf/execlog.bpf.c ────────────────▶  bpf/execlog.bpf.o
                                            │
                             go run  │      │ bpf2go reads this .o, emits
                          bpf2go ────┘      │ typed Go bindings:
                                            ▼
                              bpf/execlog_bpfel.go  +  bpf/execlog_bpfel.o
                                            │
                                 go build   │
                                            ▼
                                         execlog
```

`bpf2go` is `cilium/ebpf`'s code generator. It embeds the compiled BPF
bytecode as a Go byte slice and produces a typed struct with one Go field
per map and program in your `.bpf.c`.

## Steps

1. Open `challenge/bpf/execlog.bpf.c` and implement the 3 TODOs.
2. Open `challenge/main.go` and implement the 4 TODOs.
3. Build:
   ```bash
   cd challenge
   make            # runs go generate + go build inside a builder container
   ```
4. Run in the cluster:
   ```bash
   make run        # kubectl apply -f manifests/daemonset.yaml
   make logs
   ```
5. Verify:
   ```bash
   make verify LAB=04
   ```

> **Important:** the build uses a Docker-based builder so you do **not**
> need Clang + libbpf installed on macOS. The `Makefile` takes care of it.

## Key learning checkpoints

- You'll see Clang reject your first attempt because of a verifier error.
  Read the log; fix the bound.
- You'll learn the difference between `BPF_MAP_TYPE_PERCPU_HASH` and
  `BPF_MAP_TYPE_HASH` on a multi-CPU node (add a `kubectl top node`).
- You'll see that the skeleton-based Go code is ~60 lines and does not
  depend on libbpf.

## Next

[`../lab-05-xdp/README.md`](../lab-05-xdp/README.md)
