---
name: index-audit
description: One-shot, read-only audit of the git index before every commit — the staged files with diffstat, a warning for any staged path that should never be committed (env files, keys, logs, top-level coverage and tmp, and anything the repo's ignore rules cover, named with the rule), and the working-tree changes left outside the index. Run it immediately before each `git commit` in any repo, in place of the `git diff --cached --stat` + `git status --short` pair.
allowed-tools: Bash(~/.claude/skills/index-audit/index-audit*)
---

# Index audit

What am I about to commit, and what am I leaving behind? One call.

## Run

From the repo root, right before `git commit`:

```bash
~/.claude/skills/index-audit/index-audit
~/.claude/skills/index-audit/index-audit -C ~/src/other-repo   # a sibling repo, no cd chain
~/.claude/skills/index-audit/index-audit --strict              # exit 4 on any warning
```

Output:

```text
Staged:
 lib/foo.rb           | 12 +++++---
 spec/lib/foo_spec.rb |  8 ++++++
 2 files changed, 17 insertions(+), 3 deletions(-)
WARN: staged tmp/rspec-full.log (log file)

Outside the index:
 M .development/prd/PRD-0001.md
?? notes.md
```

## Reading it

- **Staged** is the commit. If a file you expected is missing here
  and present under *Outside the index*, stage it; if a file you did
  not expect is here, unstage it. Either way, do not commit yet.
- **WARN** names a staged path that should not be committed, and
  why. Two kinds:
  - *By name*: `.env*`, key material, `*.log`, `node_modules/`,
    `.DS_Store`, SimpleCov resultsets anywhere, and `coverage/` and
    `tmp/` at the top level only. Secrets are matched by name because
    a repo may never have thought to ignore them. Extend the list in
    the script, not per repo.
  - *By the repo's ignore rules*: any other staged path that
    `.gitignore` (or `.git/info/exclude`, or the global excludes file)
    covers was force-added, and the warning quotes the rule:
    `WARN: staged web/coverage/lcov.info (ignored by .gitignore:4: /web/coverage/)`.
    A rule that re-includes a path (`!keep.txt`) does not warn.

  Before unstaging, check which kind it is: an ignore-rule warning on
  a file you meant to commit means the rule is too broad, and the fix
  is in `.gitignore`.
- **Outside the index** is what this commit leaves behind. Empty is
  the common case for a single-concern commit; non-empty is fine when
  the leftovers belong to the next commit, and a smell otherwise.

## Exit codes

| Code | Meaning |
|------|---------|
| 0    | staged changes listed; warnings printed but not fatal |
| 3    | nothing staged, a commit now would be empty |
| 4    | `--strict` and at least one warning |
| 12   | not a git work tree, or bad arguments |

## Why this is a tool

The audit-before-commit rule existed as a habit ("`git diff --cached
--stat` before every commit") and was carried out as two ad-hoc
commands, each a separate permission prompt and a separate read. A
habit enforced by vigilance decays; a named command with one
allowlist line does not, and it can carry the never-commit check the
habit never had.

## Tests

```bash
bats skills/index-audit/test/
shellcheck skills/index-audit/index-audit
```
