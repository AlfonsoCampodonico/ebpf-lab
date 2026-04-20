// SPDX-License-Identifier: GPL-2.0 OR BSD-3-Clause
#include "vmlinux.h"
#include <bpf/bpf_helpers.h>
#include <bpf/bpf_endian.h>

char LICENSE[] SEC("license") = "GPL";

#define DROP_DST_PORT 4242

struct {
    __uint(type, BPF_MAP_TYPE_PERCPU_ARRAY);
    __uint(max_entries, 2);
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

    struct ethhdr *eth = data;
    if ((void *)(eth + 1) > data_end) return XDP_PASS;
    if (eth->h_proto != bpf_htons(ETH_P_IP)) { bump(0); return XDP_PASS; }

    struct iphdr *ip = (void *)(eth + 1);
    if ((void *)(ip + 1) > data_end) return XDP_PASS;
    if (ip->protocol != IPPROTO_UDP)  { bump(0); return XDP_PASS; }

    __u32 ihl_bytes = ip->ihl * 4;
    if (ihl_bytes < sizeof(*ip))      return XDP_PASS;

    struct udphdr *udp = (void *)ip + ihl_bytes;
    if ((void *)(udp + 1) > data_end) return XDP_PASS;

    if (bpf_ntohs(udp->dest) == DROP_DST_PORT) {
        bump(1);
        return XDP_DROP;
    }

    bump(0);
    return XDP_PASS;
}
