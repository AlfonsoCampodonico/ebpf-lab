# Contributing

Thanks for improving the eBPF lab. Please follow these rules to keep the
learning experience clean.

## For instructors / TAs

- **Do not commit solved challenge files.** Challenges live in
  `labs/lab-XX-*/challenge/` and must always show the TODO markers.
  Reference answers go in `solution/` and in `SOLUTION.md`.
- **Keep verifiers independent.** Every `verify.sh` must run from a
  fresh cluster (or gracefully skip) so the course can be partially
  completed.
- **Cite sources.** When adding docs, link to kernel tree commits, LWN
  articles, or conference talks. Don't paraphrase opinions as fact.

## For students

- Work inside `challenge/` only. Don't modify `solution/` or
  `verify.sh`.
- Your reflections in `REFLECTION.md` are graded; write them in your
  own words.
- If a verifier is wrong or a hint is misleading, open an issue — that's
  also a learning artifact.

## Code style

- C: `clang-format -style=llvm`, 4-space indent.
- Go: `gofmt`, `go vet`. No linter beyond that.
- Shell: `shellcheck` must be green. Use `set -euo pipefail`.
- Markdown: 80 char wrap where possible; fenced code blocks always get a
  language tag.

## Testing changes

```bash
make cluster-up
make verify-all     # runs every lab's verify.sh
make cluster-down
```
