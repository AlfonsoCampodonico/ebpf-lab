# Hints — Lab 08

## Hint 1 — Args format

`args:` describes the *arguments of the kernel function* you're hooking,
by **index**. For `security_bprm_creds_from_file(file *bprm, struct file *file)`,
index 1 is `struct file *`, which Tetragon knows how to render as a
path when you set `type: "file"`.

## Hint 2 — Selectors vs matchArgs

`selectors:` are an OR-list. Each selector has an AND-list of
`matchArgs`. A selector matches if all its `matchArgs` match.

## Hint 3 — Actions

`matchActions:` runs if the selector matches. `action: Sigkill` is the
enforcement one; `Post` is observation-only.

[SOLUTION.md](./SOLUTION.md).
