---
name: rspec-summary
description: Digest a full rspec run into the lines that decide the pre-commit gate — example tally, SimpleCov line and branch totals, any coverage-floor breach, and failures grouped by spec directory, so known local-only failures are told apart from a real one at a glance. Use after every full `bundle exec rspec` in any rspec + SimpleCov repo, or run the suite through it with --run. With --coverage FILE… it reads SimpleCov's coverage/.resultset.json and prints each file's line and branch coverage with the uncovered lines and branches, exit 0 only at 100%. Replaces the grep/awk pair over a captured log, and grep or `ruby -rjson -e` over the resultset.
allowed-tools: Bash(~/.claude/skills/rspec-summary/rspec-summary.rb*)
---

# rspec-summary

The full suite prints two thousand lines; five of them answer the
pre-commit question. This reads those five.

## Run

From the repo root:

```bash
~/.claude/skills/rspec-summary/rspec-summary.rb --run            # run, tee to tmp/rspec-full.log, summarize
~/.claude/skills/rspec-summary/rspec-summary.rb                  # summarize tmp/rspec-full.log
~/.claude/skills/rspec-summary/rspec-summary.rb --files some.log # per-file failure counts too
```

Output:

```text
3361 examples, 24 failures, 81 pending
Line coverage: 5625 / 5625 (100.00%)
Branch coverage: 1397 / 1397 (100.00%)
Failures by directory:
    24  spec/e2e
rspec exit: 1
```

The coverage lines are printed as SimpleCov wrote them, so their
form says which SimpleCov the repo runs: 1.x prints the form above,
0.22 and earlier print `Line Coverage: 100.0% (5625 / 5625)`. Both
are read.

## Reading it

- **Failures confined to a directory the repo already knows fails
  locally** (dbb: `spec/e2e`, DBB-0389) is the expected local state.
  Any other directory in the list is a real failure.
- **`FLOOR:`** means a SimpleCov `minimum_coverage` gate tripped. In
  dbb, find the gap with `scripts/coverage-gaps.rb`.
- **`ABORTED:`** is SimpleCov's "Stopped processing SimpleCov as a
  previous error ... has been detected". It prints whenever the
  process exits non-zero, including an ordinary failed suite. In that
  path SimpleCov still formats the report, so the coverage lines above
  it are a measurement of what ran, but it **skips the
  `minimum_coverage` check**. A failed local run therefore never
  exercises the floor; only a passing run does.
- The local figure is for the gate. For a number to quote in a
  ticket, use the repo's CI-side reader (dbb: the `ci-coverage` skill).

## One file's coverage

```bash
~/.claude/skills/rspec-summary/rspec-summary.rb --coverage lib/first_team/map_art/frame.rb
~/.claude/skills/rspec-summary/rspec-summary.rb --coverage lib/first_team/map_art/      # every .rb under it
~/.claude/skills/rspec-summary/rspec-summary.rb --coverage --resultset other/.resultset.json FILE
~/.claude/skills/rspec-summary/rspec-summary.rb --coverage --all-entries FILE          # sum parallel entries
```

Output:

```text
coverage/.resultset.json: newest of 1 entry: "RSpec" (2026-12-23 11:05:14)
lib/first_team/map_art/frame.rb
  lines     14 / 20 (70.00%)
  branches  0 / 4 (0.00%)
  uncovered lines: 40-41, 43, 45, 51-52
  uncovered branches: 43 unless/else, 43 unless/then, 52 if/else, 52 if/then
```

An uncovered branch is printed as the line its arm starts on, the
condition (`if`, `unless`, `case`, `&.`, …) and the arm (`then`,
`else`, `when`, …), as SimpleCov names them.

- **FILE** is a path from the repo root (the cwd) or an absolute
  path; a directory means every `.rb` under it. A file no spec
  loaded is listed as not in the resultset and counts as short of
  100%. A key written in another checkout (CI, a renamed folder) is
  matched by its path from the repo root.
- **Which entry.** SimpleCov keeps one entry per command name, each
  with a timestamp; parallel runs leave several. The first line
  names the entry read and its time: the newest by default, or with
  `--all-entries` every entry, their counts summed.
- **Why.** Agents read per-file coverage with `grep -oE` over
  `.resultset.json` piped into another `grep`, or with `ruby -rjson
  -e`; a piped command matches no allowlist entry and prompts every
  time, and the raw arrays need counting by hand.
- The resultset is the last run's. After a narrow run it holds only
  what that run loaded; for the gate's figure, run the full suite
  first (`--run`).

## Exit codes

| Code | Meaning |
|------|---------|
| 0    | summary printed (a summarize-only call never mirrors the suite); with `--coverage`, every FILE at 100% line and branch |
| 1    | `--run` and the suite failed; with `--coverage`, a FILE short of 100% |
| 10   | bad arguments, or a FILE that is neither on disk nor in the resultset |
| 11   | log missing, or no rspec summary line in it; with `--coverage`, the resultset missing, unparsable or empty |

## Why --run clears the resultset

SimpleCov merges results within a time window. A narrow run left in
`coverage/.resultset.json` blends into the full run and moves the
figure with no code change. `--run` deletes it first.

## Tests

```bash
bats skills/rspec-summary/test/
```

## Why this is global

Lives in `dave-skills` and is symlinked into `~/.claude/skills/`, so
every agent has it in every rspec repo. It reads nothing repo-specific:
rspec's own summary line, SimpleCov's own totals and resultset, and
the `rspec ./spec/...` re-run lines.
