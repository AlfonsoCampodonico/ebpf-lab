# Lab 05 — XDP: Line-rate Packet Filtering

**Concepts:** XDP hook, packet parsing under the verifier, `XDP_DROP` vs
`XDP_PASS`, packet-size bound checks.
**Estimated time:** 3 hours.
**Prereq:** [docs/03-program-types.md](../../docs/03-program-types.md).

## Context

XDP (eXpress Data Path) runs *in the NIC driver receive path* — before
the kernel allocates an `sk_buff`. This is the fastest possible place to
drop a packet: a few nanoseconds per packet, enough for DDoS mitigation
at 40 Gbps.

Under Kind on macOS, native XDP is not available (the veth driver
supports only generic XDP), but generic XDP is fine for learning.

## Story

Your cluster is under a synthetic UDP flood on port 4242. You must write
an XDP program that drops those UDP packets on the receiving node while
letting everything else through.

## Challenge

Implement `challenge/bpf/xdp_drop.bpf.c`:

- Attaches as `SEC("xdp")` to an interface.
- Parses Ethernet → IPv4 → UDP.
- **Drops** (`XDP_DROP`) any UDP packet with `dest_port == 4242`.
- Passes everything else.

**Verifier traps** you'll fall into:

- Not bound-checking `data + sizeof(hdr)` against `data_end`.
- Not converting `dest` port from network byte order.
- Using `skb` helpers (those are TC-only, not XDP).

## Running

```bash
# deploy a UDP flooder and a loader pod on the same worker
kubectl apply -f manifests/

# load the program (wrapped for you in challenge/attach.sh)
./challenge/attach.sh

# watch the drop counter
./challenge/counter.sh
```

## Stretch — count packets per L4 protocol

Add a `BPF_MAP_TYPE_PERCPU_ARRAY` of size 256, index by IP protocol,
increment per packet. Dump from user space; you should see UDP (17) drop
rate and TCP (6) pass rate.

## Verify

```bash
make verify LAB=05
```

## Next

[`../lab-06-tc/README.md`](../lab-06-tc/README.md)
