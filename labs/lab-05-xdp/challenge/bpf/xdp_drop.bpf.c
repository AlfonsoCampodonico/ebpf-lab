// SPDX-License-Identifier: GPL-2.0 OR BSD-3-Clause
//
// Lab 05 skeleton. Drop UDP traffic to port 4242; pass everything else.

#include "vmlinux.h"
#include <bpf/bpf_helpers.h>
#include <bpf/bpf_endian.h>

char LICENSE[] SEC("license") = "GPL";

#define DROP_DST_PORT 4242

struct {
    __uint(type, BPF_MAP_TYPE_PERCPU_ARRAY);
    __uint(max_entries, 2);    // [0]=passed [1]=dropped
    __type(key, __u32);
    __type(value, __u64);
} counters SEC(".maps");

static __always_inline void bump(__u32 idx)
{
    __u64 *v = bpf_map_lookup_elem(&counters, &idx);
    if (v) (*v)++;
}

SEC("xdp")
int xdp_drop(struct xdp_md *ctx)
{
    void *data     = (void *)(long)ctx->data;
    void *data_end = (void *)(long)ctx->data_end;

    // TODO 1: bound-check for ethhdr.
    //   struct ethhdr *eth = data;
    //   if ((void *)(eth + 1) > data_end) return XDP_PASS;

    // TODO 2: only handle IPv4.
    //   if (eth->h_proto != bpf_htons(ETH_P_IP)) { bump(0); return XDP_PASS; }

    // TODO 3: bound-check for iphdr.
    //   struct iphdr *ip = (void *)(eth + 1);
    //   if ((void *)(ip + 1) > data_end) return XDP_PASS;

    // TODO 4: only handle UDP.
    //   if (ip->protocol != IPPROTO_UDP) { bump(0); return XDP_PASS; }

    // TODO 5: bound-check for udphdr (note ip->ihl * 4 header length).
    //   struct udphdr *udp = (void *)ip + ip->ihl * 4;
    //   if ((void *)(udp + 1) > data_end) return XDP_PASS;

    // TODO 6: compare bpf_ntohs(udp->dest) == DROP_DST_PORT; drop if match.

    bump(0);
    return XDP_PASS;
}
