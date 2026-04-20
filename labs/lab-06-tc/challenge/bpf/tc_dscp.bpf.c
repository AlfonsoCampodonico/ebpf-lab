// SPDX-License-Identifier: GPL-2.0 OR BSD-3-Clause
//
// Lab 06 skeleton — mark egress packets with DSCP EF (46).

#include "vmlinux.h"
#include <bpf/bpf_helpers.h>
#include <bpf/bpf_endian.h>

char LICENSE[] SEC("license") = "GPL";

#define TC_ACT_OK  0
#define DSCP_EF    46

SEC("tc")
int tc_mark_dscp(struct __sk_buff *skb)
{
    void *data     = (void *)(long)skb->data;
    void *data_end = (void *)(long)skb->data_end;

    // TODO 1: bound-check ethhdr
    // TODO 2: return TC_ACT_OK for non-IPv4
    // TODO 3: bound-check iphdr
    // TODO 4: read old tos
    // TODO 5: new tos = (DSCP_EF << 2) | (old & 0x3)   // preserve ECN bits
    // TODO 6: bpf_skb_store_bytes to write new tos
    //         AND bpf_l3_csum_replace to fix checksum.
    //         See SOLUTION.md for the exact offsets.

    return TC_ACT_OK;
}
