# 04 — eBPF Maps

A **map** is a kernel-managed key/value data structure. It is the *only*
way for an eBPF program to persist state across invocations, and the *only*
efficient way for user space to observe what eBPF programs are doing.

## 1. Anatomy of a map

Every map has:

- a **type** (hash table, array, ring buffer, ...);
- a **key size** and **value size** (bytes);
- a **max entries** count;
- optionally **per-CPU** semantics;
- optionally a **pin path** under `/sys/fs/bpf`.

Maps are created by the `bpf(BPF_MAP_CREATE)` syscall, or declaratively in
BPF ELF sections that `libbpf` materializes at load time:

```c
struct {
    __uint(type, BPF_MAP_TYPE_HASH);
    __uint(max_entries, 1024);
    __type(key, __u32);
    __type(value, __u64);
} counts SEC(".maps");
```

## 2. Map types, by use case

### Generic key/value

| Type | Key | Behavior |
|------|-----|----------|
| `BPF_MAP_TYPE_HASH` | any | General hash table |
| `BPF_MAP_TYPE_LRU_HASH` | any | Hash with LRU eviction |
| `BPF_MAP_TYPE_ARRAY` | `u32` index | Fixed-size array, pre-allocated |
| `BPF_MAP_TYPE_PERCPU_HASH` | any | Separate table per CPU (no locking) |
| `BPF_MAP_TYPE_PERCPU_ARRAY` | `u32` | Per-CPU array (perf counters) |

**Per-CPU variants** are critical for performance. A global hash under
contention from 64 CPUs is slow; a per-CPU hash has no cross-CPU traffic —
user space sums the N copies when it wants a global total.

### Streaming kernel → user

| Type | Behavior |
|------|----------|
| `BPF_MAP_TYPE_PERF_EVENT_ARRAY` | Per-CPU perf ring buffers (pre-5.8 default) |
| `BPF_MAP_TYPE_RINGBUF` | Single MPSC ring buffer (5.8+, preferred) |

`RINGBUF` is **the** way to push events. It's lockless, supports
`bpf_ringbuf_reserve()`/`commit()` so you can write the payload in place,
and scales to millions of events/second.

### Networking

| Type | Use |
|------|-----|
| `BPF_MAP_TYPE_LPM_TRIE` | IP prefix matching (longest prefix) |
| `BPF_MAP_TYPE_DEVMAP` | Array of net interface indexes (for `XDP_REDIRECT`) |
| `BPF_MAP_TYPE_SOCKMAP` / `SOCKHASH` | Fast socket-to-socket redirection |
| `BPF_MAP_TYPE_XSKMAP` | AF_XDP zero-copy sockets |

### Program control flow

| Type | Use |
|------|-----|
| `BPF_MAP_TYPE_PROG_ARRAY` | **Tail calls**: jump to another program by index |
| `BPF_MAP_TYPE_STACK_TRACE` | Capture kernel/user call stacks |

## 3. Helpers for accessing maps

From inside an eBPF program:

```c
value = bpf_map_lookup_elem(&my_map, &key);   // read
bpf_map_update_elem(&my_map, &key, &value, BPF_ANY);  // write
bpf_map_delete_elem(&my_map, &key);           // remove
```

From user space (pseudocode with libbpf):

```c
int fd = bpf_map__fd(skel->maps.my_map);
bpf_map_lookup_elem(fd, &key, &value);
bpf_map_update_elem(fd, &key, &value, 0);
```

Or from the command line:

```bash
sudo bpftool map dump name my_map
sudo bpftool map update name my_map key 0x01 0x00 0x00 0x00 value 0x2a 0 0 0 0 0 0 0
```

## 4. Pinning & sharing

`bpftool map pin name my_map /sys/fs/bpf/my_map` makes the map outlive the
process. Any subsequent program that references `/sys/fs/bpf/my_map` (e.g.
with `BPF_OBJ_GET`) reuses the same kernel object. This is how Cilium
shares state between its agent and dozens of distinct BPF programs.

## 5. Gotchas

- **Max entries is fixed at creation.** Size it generously; resizing means
  create-new + copy.
- **Per-CPU arrays are pre-allocated** at `max_entries * nr_cpus * value_size`
  bytes of kernel memory. A per-CPU array with `max_entries = 1M` and a 64 B
  value on a 64-CPU host eats **4 GiB**.
- **Lookups that miss return `NULL`**, and the verifier *forces you to
  check for `NULL`* before dereferencing the result.
- **Ring buffer reservations must be committed or discarded**; leaking
  reservations wedges the buffer.

---

## Worked example — per-CPU hit counter

```c
struct {
    __uint(type, BPF_MAP_TYPE_PERCPU_HASH);
    __uint(max_entries, 1024);
    __type(key, __u32);      // PID
    __type(value, __u64);    // count
} hits SEC(".maps");

SEC("tracepoint/syscalls/sys_enter_openat")
int on_open(struct trace_event_raw_sys_enter *ctx)
{
    __u32 pid = bpf_get_current_pid_tgid() >> 32;
    __u64 *v = bpf_map_lookup_elem(&hits, &pid);
    if (v) {
        __sync_fetch_and_add(v, 1);
    } else {
        __u64 one = 1;
        bpf_map_update_elem(&hits, &pid, &one, BPF_ANY);
    }
    return 0;
}
```

User space periodically dumps the map and sums across CPUs to produce
"top-N processes opening files". **Lab 04** builds exactly this.

---

## Check your understanding

1. When should you choose `PERCPU_HASH` over `HASH`?
2. Why is `RINGBUF` usually preferred over `PERF_EVENT_ARRAY` on modern
   kernels?
3. You want to match a destination IP against a set of 50k CIDRs. Which
   map type?
4. What does "pinning" a map do, and when is it useful?

➡ Next: [Helpers & CO-RE](./05-helpers-and-core.md)
