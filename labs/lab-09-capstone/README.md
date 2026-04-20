# Lab 09 — Capstone

**Duration:** two weeks. **Team size:** individual or pairs.

You have spent eight labs learning to read, write, and reason about eBPF.
In the capstone you design and build a novel tool, then defend it.

## Deliverables

1. **Design doc** (2–5 pages, PDF) due at end of Week 11. Must cover:
   - Problem statement and motivation.
   - Hook points and program types, with justification.
   - Map layout (types, keys, values, sizing).
   - Verifier considerations — what's the likely rejection risk?
   - Performance envelope (events/sec, memory, CPU budget).
   - Threat model (if security tool) or measurement error (if tracing).
2. **Implementation.** Code in this directory (`lab-09-capstone/`).
   Must include:
   - BPF program(s) in C (or Rust via Aya), libbpf skeleton or
     `cilium/ebpf` generated bindings.
   - User-space loader in Go, Rust, or Python.
   - Kubernetes manifests to run it (DaemonSet or Deployment).
   - `verify.sh` that demonstrates success.
   - `README.md` with build/run instructions.
3. **Oral defense** in Week 12 (20 min). Expect questions on:
   - "Why a kprobe here instead of a tracepoint?"
   - "What does your verifier log look like?"
   - "What happens to your program if the ring buffer is full?"
   - "How would you scale this to 1000 nodes?"

## Suggested project ideas

None of these are trivial; all are achievable in two weeks.

1. **TCP retransmit detector**: emit an event when TCP retransmits on a
   socket exceed threshold within a window, with the 5-tuple. Extend:
   correlate with the pod identity (like Cilium does).
2. **File-integrity monitor**: hash critical files once at agent start;
   hook `vfs_write` / `security_file_open` and alert when one is
   modified. Track per-pod.
3. **Exec lineage tracker**: reconstruct full process trees from `exec`
   + `fork` events (tracepoints or fentry). Store in a
   `BPF_MAP_TYPE_HASH` keyed by PID. Detect suspicious lineages
   (e.g., `apache → sh → curl`).
4. **Per-pod DNS latency histograms**: TC/socket-level DNS parsing,
   latency measurement between query and response per pod, P99 reported.
5. **Kernel-allocation pressure profiler**: hook `kmem_cache_alloc`,
   attribute to tgid, surface top allocators. Compare against
   `/proc/meminfo`.
6. **HTTP status code histograms without sidecar**: TC + `cilium/ebpf`
   parse minimal HTTP/1.1 response headers, histogram by pod.
7. **L4 SYN-flood mitigator**: XDP that rate-limits SYN per source IP via
   `BPF_MAP_TYPE_LPM_TRIE` + token buckets.
8. **Kubernetes node boot profiler**: trace every binary exec'd during
   the first 5 minutes after boot, visualise as a flame graph.

Pick one, propose your own, or combine. Email your advisor your choice
by end of Week 10.

## Grading rubric

| Criterion | Max |
|-----------|-----|
| Design doc: clarity, correctness | 20 |
| Implementation: compiles, runs, verifies | 25 |
| Implementation: code quality, error handling | 15 |
| Evidence of verifier struggle (logs, commits showing learning) | 10 |
| Oral defense: correctness of answers | 20 |
| Oral defense: depth of understanding | 10 |

## Starter template

```
lab-09-capstone/
├── README.md           <- overwrite with your project description
├── DESIGN.md           <- your design doc (or link to PDF)
├── bpf/
│   └── prog.bpf.c
├── cmd/
│   └── agent/
│       └── main.go
├── manifests/
├── verify.sh
└── Makefile
```

An empty starter is provided in [`template/`](./template) — copy it,
rename, start coding.
