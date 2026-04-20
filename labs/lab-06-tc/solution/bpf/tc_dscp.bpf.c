// SPDX-License-Identifier: GPL-2.0 OR BSD-3-Clause
#include "vmlinux.h"
#include <bpf/bpf_helpers.h>
#include <bpf/bpf_endian.h>

char LICENSE[] SEC("license") = "GPL";

#define TC_ACT_OK  0
#define DSCP_EF    46
#define TOS_OFF    (sizeof(struct ethhdr) + offsetof(struct iphdr, tos))

SEC("tc")
int tc_mark_dscp(struct __sk_buff *skb)
{
    void *data     = (void *)(long)skb->data;
    void *data_end = (void *)(long)skb->data_end;

    struct ethhdr *eth = data;
    if ((void *)(eth + 1) > data_end) return TC_ACT_OK;
    if (eth->h_proto != bpf_htons(ETH_P_IP)) return TC_ACT_OK;

    struct iphdr *ip = (void *)(eth + 1);
    if ((void *)(ip + 1) > data_end) return TC_ACT_OK;

    __u8 old_tos = ip->tos;
    __u8 new_tos = ((__u8)DSCP_EF << 2) | (old_tos & 0x3);
    if (old_tos == new_tos) return TC_ACT_OK;

    // Fix the IPv4 header checksum for the single-byte change.
    bpf_l3_csum_replace(skb,
        sizeof(struct ethhdr) + offsetof(struct iphdr, check),
        old_tos, new_tos, sizeof(__u8));

    // Write the new tos byte back into the packet.
    bpf_skb_store_bytes(skb, TOS_OFF, &new_tos, sizeof(new_tos), 0);

    return TC_ACT_OK;
}
