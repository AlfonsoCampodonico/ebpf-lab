# Hints — Lab 04

## Hint 1 — Map declaration

```c
struct {
    __uint(type, BPF_MAP_TYPE_PERCPU_HASH);
    __uint(max_entries, 4096);
    __type(key,   __u32);
    __type(value, __u64);
} counts SEC(".maps");
```

## Hint 2 — Lookup-or-init idiom

```c
__u64 *c = bpf_map_lookup_elem(&counts, &tgid);
if (c) {
    __sync_fetch_and_add(c, 1);
} else {
    __u64 one = 1;
    bpf_map_update_elem(&counts, &tgid, &one, BPF_ANY);
}
```

## Hint 3 — Reading user memory

`ctx->args[0]` is a `__u64` but it's really a user-space pointer. Cast
it, then use `bpf_probe_read_user_str`:

```c
bpf_probe_read_user_str(&e->filename, sizeof(e->filename),
                        (const void *)ctx->args[0]);
```

## Hint 4 — Per-CPU map iteration in Go

```go
var key uint32
var perCPU []uint64         // cilium/ebpf will size this to runtime.NumCPU()
it := m.Iterate()
for it.Next(&key, &perCPU) {
    var total uint64
    for _, v := range perCPU { total += v }
    ...
}
```

Full solution in `../solution/`.
