# Lab 06 — TC: Classifying and Shaping

**Concepts:** TC classifier programs, `__sk_buff`, egress policy,
interaction with the rest of the Linux qdisc pipeline.
**Estimated time:** 3 hours.
**Prereq:** [docs/03-program-types.md](../../docs/03-program-types.md).

## Why TC if we have XDP?

XDP sees raw packets before `sk_buff`. TC sees `sk_buff` — so you have:
- full connection tracking metadata,
- egress as well as ingress hooks,
- routing decisions already made,
- access to `bpf_redirect`, `bpf_skb_*` helpers XDP doesn't have.

The trade-off is a little more per-packet overhead. Cilium's policy
enforcement lives here, not at XDP.

## Story

You want to mark every packet leaving a pod labeled
`sensitivity=high` with DSCP 46 (Expedited Forwarding), so a WAN device
downstream can prioritise it. Do this in TC egress.

## Challenge

Implement `challenge/bpf/tc_dscp.bpf.c`:

- Attaches at `SEC("tc")` on egress of a pod's `eth0`.
- Parses Ethernet + IPv4.
- Sets `iphdr.tos` to `(46 << 2)` (DSCP is the top 6 bits of TOS).
- Recomputes the IPv4 checksum using `bpf_l3_csum_replace`.
- Returns `TC_ACT_OK`.

## Verify

```bash
make verify LAB=06
```

Structural grading plus compile-and-attach.

## Next

[`../lab-07-cilium/README.md`](../lab-07-cilium/README.md)
