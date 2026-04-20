# Solution — Lab 06

See [`solution/bpf/tc_dscp.bpf.c`](./solution/bpf/tc_dscp.bpf.c).

## Discussion

- `bpf_l3_csum_replace` is the canonical way to keep the IPv4 header
  checksum valid after mutating a header field. The alternative — a full
  recomputation — is slower and much easier to get wrong.
- `bpf_skb_store_bytes(skb, off, buf, len, flags)`: `flags = 0` here.
  `BPF_F_RECOMPUTE_CSUM` is for the **L4** checksum; we handle L3
  manually.

## Attaching with `tc`

```bash
tc qdisc add dev eth0 clsact
tc filter add dev eth0 egress bpf direct-action obj tc_dscp.bpf.o sec tc
```

The `direct-action` keyword lets your program's return value be the
direct classifier action — `TC_ACT_OK`, `TC_ACT_SHOT`, etc.

## Observation

```bash
tcpdump -n -vvv -i eth0 'ip and (ip[1] & 0xfc >> 2) == 46'
```

Or inspect from the other side:

```bash
tcpdump -n -vvv 'ip[1] == 0xb8'   # 46<<2 | 0 = 0xb8
```
