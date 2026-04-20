# Hints — Lab 06

## Hint 1 — Byte offsets

A TC program receives `__sk_buff`; the packet starts at `skb->data` with
the **Ethernet header included**. So the IPv4 `tos` byte is at
offset `sizeof(ethhdr) + offsetof(iphdr, tos)`.

## Hint 2 — Checksum fixup

`bpf_l3_csum_replace(skb, csum_offset, from, to, size)` applies the
incremental-update algorithm defined in RFC 1624. You pass it the offset
of the `check` field and the 2-byte (or here, 1-byte) before/after.

## Hint 3 — Why ECN preservation?

The TOS byte is actually DSCP (6 bits) + ECN (2 bits). If you stomp the
whole byte, you break ECN-enabled connections. Mask and OR.

[SOLUTION.md](./SOLUTION.md).
