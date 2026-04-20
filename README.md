# eBPF University Lab

> A hands-on, university-grade curriculum for learning **eBPF** from first
> principles, culminating in production-grade Kubernetes networking and
> runtime security use cases.

This repository provides a self-contained learning environment:

- **Theory** in [`docs/`](./docs) — what eBPF is, how the verifier works,
  program types, maps, helpers, CO-RE, and where it is used in production.
- **A local Kubernetes cluster** created with [`kind`](https://kind.sigs.k8s.io/)
  in [`cluster/`](./cluster) — privileged, tuned for eBPF workloads.
- **Nine progressive labs** in [`labs/`](./labs) — each with a challenge, a
  hint file, an automated verifier, and a reference solution.
- **A capstone project** where students design and implement their own eBPF
  tool and defend the design.

---

## Who this is for

- Senior undergraduate / graduate students in an Operating Systems, Networks,
  Distributed Systems, or Cloud Security course.
- Self-directed engineers preparing for roles in observability, networking,
  or platform security.

**Prerequisites**

- Comfort with C, Go, or Python.
- Basic Linux systems knowledge (processes, syscalls, filesystems).
- Basic Kubernetes vocabulary (pod, service, node).

---

## Curriculum at a glance

| # | Lab | Concepts | Est. time |
|---|-----|---------|-----------|
| 01 | Hello eBPF | bpftrace, probes, first programs | 1 h |
| 02 | kprobes | Hooking kernel functions, syscall tracing | 2 h |
| 03 | Tracepoints & USDT | Stable ABIs, user-space probes | 2 h |
| 04 | eBPF Maps | Hash/array/ring-buffer, kernel↔user IPC | 3 h |
| 05 | XDP | Line-rate packet filtering, DDoS drop | 3 h |
| 06 | TC (Traffic Control) | Ingress/egress shaping, L7 classification | 3 h |
| 07 | Cilium CNI | Identity-based policy, service mesh primitives | 4 h |
| 08 | Tetragon | Runtime security, process & network enforcement | 3 h |
| 09 | Capstone | Design & implement your own eBPF tool | 8–12 h |

See [`docs/SYLLABUS.md`](./docs/SYLLABUS.md) for weekly pacing and grading rubrics.

---

## Quick start

```bash
# 1. Install prerequisites (docker, kind, kubectl, helm, bpftool, bpftrace)
make check

# 2. Bring up the eBPF-enabled Kind cluster
make cluster-up

# 3. Open the first lab
cd labs/lab-01-hello-ebpf
cat README.md

# 4. When you think you're done:
make verify LAB=01

# 5. Tear everything down
make cluster-down
```

Each lab also works standalone: `cd labs/lab-0X && ./verify.sh`.

---

## Repository layout

```
ebpf-lab/
├── README.md                  <- you are here
├── Makefile                   <- orchestration entry points
├── docs/                      <- theory, reading order in docs/README.md
├── cluster/                   <- kind config + bootstrap scripts
├── labs/
│   ├── lab-01-hello-ebpf/
│   ├── lab-02-kprobes/
│   ├── lab-03-tracepoints/
│   ├── lab-04-maps/
│   ├── lab-05-xdp/
│   ├── lab-06-tc/
│   ├── lab-07-cilium/
│   ├── lab-08-tetragon/
│   └── lab-09-capstone/
└── tools/                     <- shared shell helpers and verifier library
```

Each `labs/lab-XX-*/` directory follows the same shape:

```
lab-XX-name/
├── README.md        <- theory recap + challenge
├── HINTS.md         <- progressive hints (look only when stuck)
├── SOLUTION.md      <- reference solution (instructor copy)
├── manifests/       <- k8s YAMLs, BPF programs, helper scripts
└── verify.sh        <- automated grader
```

---

## Academic integrity

Solutions are committed in `SOLUTION.md`. In a real course, instructors are
expected to either (a) strip these on the student fork or (b) trust students
and use `verify.sh` alongside oral defenses. The verifiers test
**observable behavior**, not code shape — copying a solution verbatim will
pass automated checks, so the capstone + oral defense carry the grade.

---

## License

MIT. See [`LICENSE`](./LICENSE).
