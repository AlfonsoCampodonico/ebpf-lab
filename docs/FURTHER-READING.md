# Further reading

## Books

- Liz Rice, *Learning eBPF*, O'Reilly, 2023.
- Brendan Gregg, *BPF Performance Tools*, Addison-Wesley, 2019.
- David Calavera & Lorenzo Fontana, *Linux Observability with BPF*,
  O'Reilly, 2019.

## Canonical docs

- Kernel: `Documentation/bpf/` in the Linux source tree.
- [ebpf.io](https://ebpf.io) — curated intro and links.
- [libbpf-bootstrap](https://github.com/libbpf/libbpf-bootstrap) —
  minimal reference projects.
- [cilium/ebpf docs](https://pkg.go.dev/github.com/cilium/ebpf).
- [Aya Book](https://aya-rs.dev/book/).

## Papers & talks

- *"The BSD Packet Filter: A New Architecture for User-level Packet
  Capture"* — McCanne & Jacobson, USENIX 1993. The original BPF paper.
- *"XDP — eXpress Data Path"* — Høiland-Jørgensen et al., CoNEXT 2018.
- *"Kernel Runtime Security Instrumentation"* — KRSI / eBPF LSM, LPC 2019.
- Alexei Starovoitov's eBPF Summit keynotes (annual, recorded on
  ebpf.io/summit).
- Brendan Gregg, *"BPF: Tracing and more"* — YAPC 2018 and USENIX LISA.

## Source trees worth reading

- `kernel/bpf/verifier.c` — the verifier itself (~20k lines, but the
  first 500 are comments explaining the algorithm).
- `samples/bpf/` — small example programs maintained in-tree.
- `tools/bpf/bpftool/` — the CLI source.
- `cilium/cilium/bpf/` — production BPF code used in real clusters.
- `cilium/tetragon/bpf/` — runtime security programs.

## Staying current

- Weekly LWN.net BPF coverage (`lwn.net/Kernel/Index/#BPF`).
- `bpf@vger.kernel.org` mailing list.
- `#bpf` on kernel.slack.com (community).
