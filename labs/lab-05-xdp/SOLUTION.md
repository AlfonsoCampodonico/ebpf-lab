# Solution — Lab 05

Reference: [`solution/bpf/xdp_drop.bpf.c`](./solution/bpf/xdp_drop.bpf.c).

## What the verifier taught you

- **Every pointer offset must be justified** by a preceding check. The
  verifier tracks the range of `data + N` and rejects the dereference if
  `data + N + sizeof(*p)` could exceed `data_end`.
- **Variable IHL is a common verifier headache.** `ihl_bytes = ip->ihl * 4`
  gives the verifier an unbounded scalar (0 to 60 bytes). Your UDP bound
  check `(void *)(udp + 1) > data_end` resolves it by recomparing every
  time.

## Why generic XDP under Kind?

Kind's veth NIC driver doesn't implement the native XDP hook. Generic
XDP attaches at a higher layer (after the kernel copies the skb) — same
verifier, same program, slower execution, fine for learning.

In production you'd use native XDP on a supporting NIC (Intel ixgbe, Mellanox
mlx5, etc.) and get ~100× more PPS.

## Why `XDP_DROP` and not `XDP_ABORTED`?

`XDP_ABORTED` records the drop as an error (`tracepoint:xdp:xdp_exception`
fires), useful for unexpected paths. For intentional policy drops, use
`XDP_DROP`.
