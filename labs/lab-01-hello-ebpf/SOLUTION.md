# Solution — Lab 01

```bpftrace
// solution/trace-execs.bt
BEGIN {
    printf("%-6s %-5s %-6s %-10s %s\n", "PID", "UID", "PPID", "COMM", "PATH");
}

tracepoint:syscalls:sys_enter_execve {
    $path = str(args->filename);
    $ppid = curtask->real_parent->tgid;
    printf("%-6d %-5d %-6d %-10s %s\n", pid, uid, $ppid, comm, $path);
    @by_path[$path] = count();
}

END {
    print(@by_path, 10);
    clear(@by_path);
}
```

Run as:

```bash
sudo bpftrace solution/trace-execs.bt
```

## Discussion — answers to the questions in the README

1. **Why do you see events from every process on the node?**
   The tracepoint fires on *every* `execve` syscall systemwide. eBPF
   programs are attached to **kernel hook points**, not to containers.
   To see only the noisy pod's events, you need a filter. Two common
   approaches:
   - Filter by `pid`/`comm` (easy, imprecise).
   - Filter by the pod's **cgroup ID**. Every pod on a node runs under a
     cgroup v2 directory like `/sys/fs/cgroup/kubepods.slice/...`. Get
     the pod's cgroup inode number, then:
     ```bpftrace
     tracepoint:syscalls:sys_enter_execve /cgroup == 0xABC.../ { ... }
     ```
   Cilium and Tetragon do exactly this, at scale, to associate kernel
   events with Kubernetes identity.

2. **Why `str(args->filename)` and not just `args->filename`?**
   `args->filename` is a `const char *` pointing into user-space memory
   of the process that called `execve`. eBPF cannot dereference arbitrary
   pointers; `str()` expands to `bpf_probe_read_user_str()`, which
   traps cleanly on a bad page.

3. **What is the overhead?**
   `bpftrace` compiles this to maybe 20 BPF instructions, JITted to
   native. Each `execve` now costs ~100 ns extra. On a typical host doing
   <1k execs/s, that's <0.01 % of a core.
