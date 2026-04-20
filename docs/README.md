# eBPF — Theory Track

Read these in order. Each doc ends with a **"Check your understanding"**
section that maps to one or more labs.

| # | Doc | What you'll learn |
|---|-----|-------------------|
| 01 | [Introduction](./01-introduction.md) | What eBPF is, why it exists, what problems it solves |
| 02 | [Architecture](./02-architecture.md) | Kernel VM, verifier, JIT, program lifecycle |
| 03 | [Program Types](./03-program-types.md) | kprobe, tracepoint, XDP, TC, LSM, cgroup, sock, ... |
| 04 | [Maps](./04-maps.md) | Shared state between kernel & user space |
| 05 | [Helpers & CO-RE](./05-helpers-and-core.md) | Helper API, BTF, portability |
| 06 | [The Verifier](./06-verifier.md) | Why some programs are rejected |
| 07 | [Tooling](./07-tooling.md) | bpftrace, BCC, libbpf, bpftool, Aya, cilium/ebpf |
| 08 | [eBPF in Kubernetes](./08-ebpf-in-kubernetes.md) | Cilium, Tetragon, Pixie, Calico |
| 09 | [Performance & Safety](./09-performance-and-safety.md) | Overhead, tail calls, loops, stack limits |

Supplementary:

- [`SYLLABUS.md`](./SYLLABUS.md) — weekly pacing and grading rubric.
- [`GLOSSARY.md`](./GLOSSARY.md) — quick-reference terms.
- [`FURTHER-READING.md`](./FURTHER-READING.md) — papers, talks, source trees.
