# Solution — Lab 08

See [`solution/no-shell.yaml`](./solution/no-shell.yaml).

## Why `security_bprm_creds_from_file`?

This is the LSM hook called during `execve()` **after** the kernel has
loaded the binary but **before** the credential switch. Killing here
guarantees the binary never runs a single instruction of user code.
Hooking `execve` entry would fire before the binary is resolved, so you
couldn't match on path. Hooking `execve` return is too late.

## Why not `LSM` type?

Tetragon uses kprobes on LSM hooks because LSM BPF programs are still
restricted on many distro kernels, and kprobes give Tetragon more control
over arguments. Semantically it's the same idea.

## Kill safety

`Sigkill` from Tetragon sends `SIGKILL` to the current task from the
kernel — it cannot be trapped. The process is dead before the syscall
returns.

## Enforcement vs observability

Tetragon supports observation-only policies (`matchActions: - action:
Post`). Start there in staging; turn on `Sigkill` after you're confident
you're not killing operational tools (e.g. your liveness probe).
