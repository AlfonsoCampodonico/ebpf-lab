# Hints — Lab 01

Only open the next hint when you're stuck after 10 minutes of trying.

## Hint 1 — Reading syscall arguments

Tracepoints expose their arguments via the magic `args` struct. For
`syscalls:sys_enter_execve` the interesting fields are:

- `args->filename` — a **user-space** pointer to the exec'd path.
- `args->argv` — `char **` of arguments.

`bpftrace` can't dereference user pointers directly; use `str()` to copy
the C string into a bpftrace string:

```bpftrace
$path = str(args->filename);
```

## Hint 2 — Counting with maps

`@name[key] = count();` is the idiom. No declaration needed.

```bpftrace
@by_path[str(args->filename)] = count();
```

At program exit, bpftrace pretty-prints any `@` maps automatically.

## Hint 3 — PPID

`bpftrace` exposes `ppid` as a built-in on modern versions. If yours
doesn't, reach into the task:

```bpftrace
$ppid = curtask->real_parent->tgid;
```

## Full solution

Available in [`SOLUTION.md`](./SOLUTION.md). Please resist opening it
until you've produced *something* that runs, even if imperfect.
