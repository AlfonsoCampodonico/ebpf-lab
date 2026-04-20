// SPDX-License-Identifier: GPL-2.0 OR BSD-3-Clause
//
// Lab 04 skeleton — "execlog".
//
// Objective: emit a ring-buffer event for every execve() and maintain a
// per-CPU hash counting execs per PID (thread-group id).
//
// When the verifier rejects a change, it's teaching you something — read
// the log carefully.

#include "vmlinux.h"
#include <bpf/bpf_helpers.h>
#include <bpf/bpf_tracing.h>
#include <bpf/bpf_core_read.h>

char LICENSE[] SEC("license") = "GPL";

#define MAX_FILENAME_LEN 128

struct event {
    __u64 ts_ns;
    __u32 pid;
    __u32 uid;
    char  comm[16];
    char  filename[MAX_FILENAME_LEN];
};

// Reserve one event per emitter so user space can do zero-copy reads.
struct {
    __uint(type, BPF_MAP_TYPE_RINGBUF);
    __uint(max_entries, 256 * 1024);    // 256 KiB
} events SEC(".maps");

// TODO 1: declare a per-CPU hash map `counts`:
//   key=u32 (tgid), value=u64 (count), max_entries=4096.
//
// struct {
//     __uint(type, BPF_MAP_TYPE_PERCPU_HASH);
//     __uint(max_entries, 4096);
//     __type(key, __u32);
//     __type(value, __u64);
// } counts SEC(".maps");

SEC("tracepoint/syscalls/sys_enter_execve")
int handle_execve(struct trace_event_raw_sys_enter *ctx)
{
    __u64 id  = bpf_get_current_pid_tgid();
    __u32 tgid = id >> 32;
    __u64 uid = bpf_get_current_uid_gid() & 0xffffffff;

    // TODO 2: bump the per-CPU counter for `tgid` in `counts`.
    //   Use bpf_map_lookup_elem + __sync_fetch_and_add, OR
    //   look-up-or-init with bpf_map_update_elem.

    struct event *e = bpf_ringbuf_reserve(&events, sizeof(*e), 0);
    if (!e) return 0;

    e->ts_ns = bpf_ktime_get_ns();
    e->pid   = tgid;
    e->uid   = (__u32)uid;
    bpf_get_current_comm(&e->comm, sizeof(e->comm));

    // TODO 3: copy the user-space filename (args->filename) into e->filename.
    //   The tracepoint struct exposes the argument as `ctx->args[0]`.
    //   You MUST use bpf_probe_read_user_str(); the buffer is 128 bytes.
    //
    //   bpf_probe_read_user_str(&e->filename, sizeof(e->filename),
    //                           (const void *)ctx->args[0]);

    bpf_ringbuf_submit(e, 0);
    return 0;
}
