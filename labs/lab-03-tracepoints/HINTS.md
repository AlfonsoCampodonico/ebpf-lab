# Hints — Lab 03

## Hint 1 — Strings in bpftrace

`strncmp(str(args->filename), "/proc/", 6)` compares the first 6 chars.
Equality is `== 0`.

## Hint 2 — Flow control

`return;` inside a tracepoint block exits the probe for this event only.

## Hint 3 — args

For `syscalls:sys_enter_openat` the interesting args are `args->filename`
(user-space char*), `args->flags` (int), `args->mode` (int).

[SOLUTION.md](./SOLUTION.md) if stuck.
