# Hints — Lab 05

## Hint 1 — Byte order

`h_proto` and `udp->dest` are **big-endian** on the wire. Compare with
`bpf_htons()` on the constant side or `bpf_ntohs()` on the field side,
never raw.

## Hint 2 — Variable-length IPv4 header

`ip->ihl` is the header length in *4-byte words*. Compute `ihl*4` and
check it's at least `sizeof(struct iphdr)` before using it as an offset,
or the verifier will reject your UDP bound check.

## Hint 3 — The verifier template for packet parsing

```c
struct X *x = (void *)prev + offset;
if ((void *)(x + 1) > data_end) return XDP_PASS;
```

This is the incantation. Always use it.

Full solution in [SOLUTION.md](./SOLUTION.md).
