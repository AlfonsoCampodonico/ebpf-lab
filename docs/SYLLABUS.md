# Syllabus — eBPF for Systems Engineers

**Course code (suggested):** CS 5XX — Special Topics in Systems Software
**Credits:** 3
**Meetings:** 2×75 min lecture + 1 × 2 h lab / week
**Duration:** 12 weeks

## Learning outcomes

By the end of the course, a student can:

1. Explain the Linux kernel extension options and when eBPF is the right
   choice.
2. Read a verifier log and fix a rejected program.
3. Write a non-trivial eBPF program in C against libbpf + CO-RE, including
   map design.
4. Build an XDP-based packet processor and reason about its performance.
5. Deploy and operate Cilium / Tetragon in a Kubernetes cluster and write
   policies that exercise their eBPF dataplane.
6. Design, implement, and defend an original eBPF tool (capstone).

## Weekly pacing

| Week | Lecture | Lab | Reading |
|------|---------|-----|---------|
| 1 | What & why of eBPF | — | Docs 01 |
| 2 | Architecture + VM | Lab 01 — Hello eBPF | Docs 02, 03 |
| 3 | Tracing: kprobes, tracepoints | Lab 02 — kprobes | Docs 03 |
| 4 | Tracing: USDT, perf events | Lab 03 — Tracepoints | Docs 07 |
| 5 | Maps & data flow | Lab 04 — Maps | Docs 04 |
| 6 | The verifier, in depth | *midterm* | Docs 06 |
| 7 | XDP networking | Lab 05 — XDP | Docs 03, 09 |
| 8 | TC, sockmap, service mesh | Lab 06 — TC | — |
| 9 | Cilium architecture | Lab 07 — Cilium | Docs 08 |
| 10 | Runtime security & LSM | Lab 08 — Tetragon | — |
| 11 | Capstone proposals | Capstone start | Docs 09 |
| 12 | Capstone defenses | Capstone due | — |

## Grading

| Component | Weight |
|-----------|--------|
| Labs 01–08 (pass/fail via `verify.sh`) | 40 % |
| Midterm (verifier-log puzzles) | 15 % |
| Capstone: written design doc | 15 % |
| Capstone: implementation | 20 % |
| Capstone: oral defense | 10 % |

## Academic integrity

Using the reference solutions in `SOLUTION.md` before attempting a lab is
a violation. The capstone is individual work; discussion of high-level
design with peers is encouraged, but implementation must be the student's.

## Suggested references

- *Learning eBPF*, Liz Rice, O'Reilly, 2023.
- *eBPF and XDP for the Linux Networking Stack*, McCanne & Starovoitov,
  LWN articles.
- *BPF Performance Tools*, Brendan Gregg, Addison-Wesley, 2019.
- Kernel source: `Documentation/bpf/` and `samples/bpf/`.
- Cilium docs, Tetragon docs.
