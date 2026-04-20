# Glossary

- **BPF** — Berkeley Packet Filter. Historically a packet-filter VM
  (1992); today the acronym is kept but means the modern eBPF VM.
- **eBPF** — "extended BPF"; the in-kernel VM + ecosystem this course
  covers.
- **BTF** — BPF Type Format. Compact description of kernel/program types
  used for CO-RE.
- **CO-RE** — Compile Once, Run Everywhere. Loader-time relocation of
  struct offsets using BTF.
- **Verifier** — Kernel component that statically analyzes an eBPF
  program before loading it.
- **JIT** — Just-In-Time compiler that converts BPF bytecode to native
  machine code.
- **Helper** — Kernel function callable from an eBPF program. Each
  program type has an allow-list.
- **Hook** — Well-defined point in the kernel where an eBPF program may
  attach (kprobe, tracepoint, XDP, TC, LSM, ...).
- **Map** — Kernel-managed data structure shared between BPF programs
  and user space.
- **Pin** — Persist a program or map under `/sys/fs/bpf/` so it outlives
  its creating process.
- **Skeleton** — Auto-generated header (`prog.skel.h`) that provides
  typed accessors for maps and programs in a libbpf project.
- **XDP** — eXpress Data Path. Program type that runs in the NIC driver
  receive path.
- **TC** — Traffic Control. Kernel subsystem for qdiscs, where
  `SCHED_CLS` / `SCHED_ACT` eBPF programs run.
- **LSM** — Linux Security Module. Hooks at security-decision points;
  eBPF can now attach there.
- **CAP_BPF** — Capability required to load BPF programs (replaced
  `CAP_SYS_ADMIN` on modern kernels).
- **Tail call** — One BPF program jumping to another via `PROG_ARRAY`
  map; does not return.
- **Trampoline** — Per-target generated code used by `fentry`/`fexit`
  programs for low-overhead attachment.
- **libbpf** — Canonical C library for loading BPF programs.
- **cilium/ebpf** — Pure-Go BPF loader library.
- **Aya** — Rust BPF framework.
- **bpftool** — Kernel-maintained CLI for inspecting and managing BPF
  state.
