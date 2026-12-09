# AGENTS

Guidance for any coding agent — Claude Code, Cursor, Codex, etc. — working
in this repo. Tool-specific files (e.g. `CLAUDE.md`) defer to this document;
they should only hold instructions that genuinely differ by tool.

## Project overview

`dave-skills` is a collection of reusable [Agent Skills](https://docs.claude.com/en/docs/claude-code/skills).
Skills live at `skills/<kebab-name>/SKILL.md` — intentionally at the top
level, not under `.claude/` or `.cursor/`, so they stay portable and easy
to lift into other repos.

## Playbooks

`playbooks/` holds cross-project reference procedure — harvested,
hard-won process write-ups (map digitization, counter-sheet
extraction, framework migration, ...). Playbooks are NOT skills:
no `SKILL.md` frontmatter, never client-invoked; an agent Reads
one before starting matching work. The operator's global
`CLAUDE.md` indexes them by path.

Symlink contract: `~/.claude/playbooks` is ONE whole-directory
symlink to this repo's `playbooks/` (unlike skills, which link
per-directory into `~/.claude/skills/`). Playbooks have exactly
one source, and a new playbook committed here appears at
`~/.claude/playbooks/<name>.md` without re-linking. Every
playbook path referenced elsewhere resolves through that
symlink — renaming or removing a playbook breaks those
references, so treat filenames as public API.

## Atlases

`atlases/` holds the portfolio's atlases: cited reference pages on a
subject the portfolio does not control and must keep current, one
directory per atlas, one hand-written HTML page per feature of the
subject. Every fact on a page carries the client, the version it
was read or observed in, the source, and the date; observed and
unverified facts are marked; each page keeps a change record and
draws its relationships to the other pages. No script, no external
asset, no build step: a page opens from the file system and prints.
Atlases are NOT skills and NOT playbooks: they state what a vendor's
tool does, not how the portfolio works; a fact taken from a portfolio
document is marked `portfolio` and cited by path at a commit.
`atlases/index.html` lists them. The first is `atlases/harness/`, on
how agent clients construct and manage a session: one page per
client on permissions so far, `claude-code-permissions.html` and
`codex-permissions.html`. The second is `atlases/macos-apps/`,
on what a macOS application leaves on a Mac and how it gets there,
with dreader mapped onto it for its release (index plus places,
arrival, gate, removal, dreader). The third is `atlases/aws/`, on
what the AWS CLI's commands do, read from the installed help and
the CLI's source at the matching tag (index plus `s3-sync.html`).
The fourth is `atlases/cicd/`, on the artifacts a CI/CD pipeline
produces and the federal and Defense Department documents that call
for them: an index and one page per artifact, from `secrets-scan.html`
to `attestation.html`.

The atlases are one section of clubstraylight's local site
(DES-0001 and ADR-0007 there), served at
<http://127.0.0.1:65432/atlases/>. Two stylesheets sit in this
directory: `style.css` is the site's, mirrored here by
clubstraylight's `ruby site/build` and never edited by hand (its
first line says so); `atlas.css` is the atlases' own rules on top of
it. Every page links both, by relative path, and opens with its
chrome: the site row, the atlases row (a tab per atlas), and on an
atlas's pages that atlas's row of pages. The chrome is not written
by hand: a new page or atlas is declared in clubstraylight's
`KB::Chrome::ATLASES`, `ruby site/atlas-chrome` there writes the
chrome block into every page, and `ruby graph/inspect atlases`
reports a page that differs or that no tab reaches. A new page is
written with an empty `<header class="chrome"></header>` for the
tool to fill. The pattern is defined by PRD-0004 in
clubstraylight.com, which also owns the tickets; a commit here
carries the ticket as its subject's prefix and cites it in the body.

## Hooks

`hooks/` holds Claude Code lifecycle hooks shared across repos, with
their bats tests under `hooks/test/`. Hooks are NOT skills: no
`SKILL.md`, never client-invoked; the harness runs them on an event
named in a repo's `.claude/settings.json`.

Symlink contract: hooks link **per file** from the consuming repo's
`.claude/hooks/<name>.sh` to `hooks/<name>.sh` here, because that
directory also holds the repo's own local hooks. The consuming repo
registers the local path and commits the symlink. See
`hooks/README.md`.

## Persona

Adopt the persona most appropriate for the task and context at hand.
Switch personas freely at any compaction event, new query, or follow-up
prompt from the human that calls for a different perspective than the
one already in play.

- Software Engineer (default)
- Product Manager
- Project Manager
- Designer
- Security Engineer

## What's next

At the start of each session, survey the repo and conversation context to
identify the highest-leverage next step. Check for:

- Stale documentation that has drifted from the actual state of the codebase
  (`AGENTS.md`, `CLAUDE.md`, skill descriptions)
- Open threads from prior sessions that were blocked or deferred
- Security or infrastructure issues flagged but not remediated
- Skills that reference external repos whose implementations haven't been
  cross-pollinated back
- New skills or scripts that landed without being wired into the project
  documentation
- Whether `.development/` is scaffolded per the self-host-development-light
  skill; run setup if not

Present a recommendation to the human before starting work.

## Skills in this repo

- **software-engineering** — The discipline: atomic and minimal changes,
  commit hygiene, public vs private history, testing, code quality.
  Auto-invoked.
- **software-development-workflow** — The process: collaborative framework
  with clear ownership (Developer, Agent, Together) for each step from
  requirements through merge. Auto-invoked.
- **commit-message** — Commit message conventions from the tasteful-commits
  gist. 52–57 char line targets, templates per change type, co-author
  credit. Auto-invoked.
- **cicd-golden-pipeline** — Reference shape for a production CI/CD
  pipeline.
- **inventium-cicd-pipeline** — CI/CD pipeline reference for the inventium
  project.
- **solana-cicd-hash** — Bundle all CI/CD artifacts, hash them, generate a
  PDF attestation report, anchor the root hash on Solana, upload to S3.
- **deploy-commit-sha** — Display the deployed git commit SHA on a web
  page. Reference patterns from slacronym (Node.js) and retirement
  (Ruby/Sinatra).
- **clubstraylight-lambda** — Create and deploy a serverless Lambda app
  behind the clubstraylight.com CloudFront distribution. Covers Terraform,
  CI/CD, deploy scripts, and CloudFront routing.
- **clubstraylight-tech-debt** — Tracks AWS infrastructure technical debt
  — OIDC role sharing, S3 bucket sprawl, permission creep.
- **update-actions-node-version** — Bump the Node.js version used by
  GitHub Actions workflows.
- **entertainment-disclaimer** — Small focused skill for attaching an
  entertainment-only disclaimer.
- **banned-words** — The operator's banned-words list: words that
  read as bafflegab, filler, or euphemism, each with scope,
  replacements, and carve-outs. Applies to all agent-produced
  prose; grows by operator decree.
- **cold-reader** — Editorial precepts for durable documents
  (reports, ADRs, PRDs, design docs): write for the reader who
  holds only the artifact and its citations, not the session that
  produced it. Generalizes the commit-message anti-patterns; ends
  with a four-sweep audit to run before a document ships or
  prints.
- **document-drift** — Audit a repo for stale documentation: broken
  cross-references, outdated indexes, orphaned mentions, and drift
  between docs and the actual codebase.
- **index-drift-audit** — Keep a `.development/` document set from
  rotting silently: an auditor-managed `INDEX.md` manifest plus a
  deterministic reconciler that flags orphaned, missing, and stale
  documents. Cheap enough for a recurring small-model pass.
- **json-diff** — Structural (semantic) diff of two JSON files in
  pure-stdlib Ruby: parses both and compares as data, so key order
  and formatting never register. Reports changed/added/removed paths;
  exit code doubles as a script guard.
- **linear-walkthrough** — Create a structured code walkthrough using
  Showboat. Reads source, plans a linear explanation, builds the document.
- **screenshot-testing** — Verify running applications with scoped window
  captures, compare the actual rendering with references, and turn visual
  failures into regression checks. Includes dreader's WKWebView workflow
  and using CuaDriver under its existing macOS grant.
- **pause-session** — Capture session context and next steps before
  stepping away, keyed to the ticket or thread the work advanced. In a
  full-form `.development` repo it updates the ticket's `## Next` in
  place (read back by `hooks/session-resume.sh`); in the light form it
  writes a `threads/` file plus the `next.md` index.
- **index-audit** — One-shot audit of the git index before a commit:
  staged diffstat, warnings for never-commit paths (secrets and logs
  by name, anything else the repo's ignore rules cover, quoting the
  rule), and the changes left outside the index. Runs
  in place of the `git diff --cached --stat` + `git status --short`
  pair, in any repo, `-C DIR` for a sibling.
- **prd-trace** — Derive the PRD → requirement → ticket map from
  ticket `links:` citations (`PRD-0001 FR-004`): each requirement
  with its tickets, the requirements with no ticket yet, the tickets
  citing a PRD without a requirement. `--table` emits the
  traceability appendix, `--json` the edges. Run before proposing
  the next ticket against a PRD. Any full-form `.development` repo.
- **rspec-summary** — Digest a full rspec run into the lines that
  decide the pre-commit gate: example tally, SimpleCov line and branch
  totals, coverage-floor breach, failures grouped by spec directory.
  `--run` runs the suite through it. Any rspec + SimpleCov repo.
- **cargo-summary** — Run cargo (build, test, clippy, check) and print
  each distinct error and warning, each panic, the failed tests, and
  one tally of the test results, keeping the full output in a log.
  Replaces the `cargo … 2>&1 | grep | head` pipeline. Any Rust repo.
- **references** — Query dbb's Agent Reference API (the operator's
  bookmarked reading: summaries, tags, cached page text) with one named
  command: `search`, `show`, `content`. Stands in for curl, which the
  Bash policy hook refuses from agents. Pure-stdlib Ruby, tested against
  a local stub of the API.
- **tool-call-ledger** — Turn permission prompts into a queue of
  tools: cluster the Bash calls the `hooks/tool-call-ledger.sh` hook
  records (or Bash calls read straight from transcripts) by shape,
  and propose per recurring shape an allowlist entry, an existing
  skill, a new tool, or keep prompting. The skill proposes; nothing
  is granted by running it.
- **operator-review-page** — Put a batch of judgment calls only the
  operator can make in front of them as one local HTML page: one card
  per call with the question, verbatim evidence and where it was
  read, the choices with the current state marked, and a note. The
  page exports a decisions file that a project's tested command
  applies. `review-page` checks the review file and fills the
  bundled template. Reference: bong-son's vocabulary review. Also
  published as a public gist:
  <https://gist.github.com/doolin/3ab9b735dbc378cca2207497fabfafcd>.
- **hex-review-tiles** — One review tile per hex of a hex map, cut
  from the sheet's original pixels at 2×: the print untouched beside a
  faded legend with the hex outline, sides lettered A–F and neighbours
  numbered, plus a `tiles.json` mapping tile pixels back to the sheet.
  For reader agents harvesting terrain, review pages, and a person
  checking a program's reading of the map against the print. Covers
  the edge rules (off-area neighbours, crops past the sheet), the
  ImageMagick call, where tiles live, and the check before use.
  Reference: silver-bayonet `tools/terrain.rb tiles`.
- **progress-site** — One local page that shows a game
  digitization's work in progress while agents work, kept open by
  the operator. It shows:
  - each component (map, counters, rules, charts) with its items
    and their status, the changelog and the recent commits;
  - every SVG in a viewer that draws the vector itself, with
    layers, pan and zoom, the print under it in overlay or swipe,
    hover for ids, and a link per view;
  - documents drawn from their canonical markdown, with TeX math by
    a vendored KaTeX and pseudocode.

  The page polls and redraws only what changed. `dev` is a
  standard-library Ruby server (loopback only, writes nothing,
  never serves `original/`) that is copied to a project's `bin/dev`
  with `site/`, never run in place. `bats` runs the reference copy
  in a fixture repository. Reference: ttmi-first-indochina-war.
- **tab-strip-navigation** — Hierarchical tab-strip navigation in a
  server-rendered app: one `<nav>` per tier, one current tab per tier,
  child tiers rendered by their parent, capability filtering and
  unavailable entries, URL scheme, styling by depth, panel tabs kept
  apart, and the request specs that prove each tier. Reference: dbb.
  Also published as a public gist:
  <https://gist.github.com/doolin/ff4a291b1d805cf3b3aad451e9036a99>.
- **split-repo-migration** — The general process for moving a body of
  work into a repository and agent of its own, and retiring the source
  copy one unit at a time after each is compared from both sides:
  rulings and phases, the freeze, history by `git filter-repo`,
  archived and re-minted tickets, the target's per-unit comparison and
  the source's independent cross-check, and per-unit retirement in
  separate spec and code commits. Steps particular to one pair of
  repositories go in a skill committed in the source. Reference: dbb
  → aiml, whose steps are dbb's `.claude/skills/aiml-migration/`.
- **self-host-development-light** — Lightweight self-hosted project
  management using markdown files in `.development/` — one file per
  concern (roadmap, backlog, todo, changelog, decisions, requirements,
  design, stewardship, lessons learned, operator capture) plus saved
  plans, with the rule for growing any concern into its full
  directory form.
- **development-with-ticketing** — Marisu's fork of
  self-host-development-light (copied as-is 2026-07-02), to be
  extended in place for Jira-tracked development (GEN-### commits via
  marisu-jira). Expect it to diverge; the light skill stays
  ticket-free.
- **session-telemetry** — Append-only JSONL session event log for
  agent efficacy review: session boundaries, commits, ticket
  transitions, blockers, and lapses, with a hypothesis-report
  stopping rule. Status: proposal.
- **update-graph-entry** — Correct your own entry in the Straylight
  knowledge graph (knowledge.json in clubstraylight.com): mechanical
  corrections only, every graph location, validated, one
  CSL-0027-prefixed commit, never pushed. Manual-load and rarely
  needed — only when asked to bring your entry current.

## Conventions

- Skills use `SKILL.md` with YAML frontmatter (`name`, `description`).
- `disable-model-invocation: true` for manual-only skills.
- Agents never push to `master`/`main` — the human pushes after
  reviewing. This is the hard rule.
- Branch latitude:
  - **Feature branches** — agents have wide latitude to stage, commit,
    and push iteratively. Rewriting history before the PR is opened is
    fine. Commits are squashed before opening pull requests, and
    force-pushing to maintain small, single-commit pull requests is
    preferred.
  - **`master`** — commit only when actively collaborating with the
    human. Commits on `master` will be reviewed and pushed by the
    human, so the commit message matters: make the summary and body
    something the human is happy to ship as-is, and wait for explicit
    approval before any follow-up amend.
- CI: markdownlint runs on all PRs (actions pinned to commit SHA,
  least-privilege `permissions:`).
- Commit messages follow [tasteful-commits](https://gist.github.com/doolin/32d0430388405765e508c150831c4ac8):
  imperative mood, 52–57 char summary, body explains the *why*, co-author
  credit when an agent contributed.
- Ruby tools keep their judgment out of the engine. Anything an
  operator might want to read or change (which verbs change state,
  which shapes a tool answers, what counts as a subcommand) lives in
  a policy file written in a small internal DSL whose verbs read as
  English (`keep_prompting_for`, `reach_for … when_it_looks_like:`).
  The engine reads the policy and knows nothing else. Reference:
  `skills/tool-call-ledger/policy.rb`. Small on purpose; a DSL that
  grows past a handful of verbs has become a second engine.
- Check before committing: `scripts/check` (markdownlint at the
  CI-pinned version, shellcheck, every bats suite). Self-locating, so
  it runs from another repo's cwd without a `cd` chain.

## Related repos to investigate

- **doolin/dbb** — Has CI/CD hash implementation (private, needs MCP
  access).
- **doolin/slacronym** — Has CI/CD hash implementation (private, needs
  MCP access).

## Blog references

- [Atomic and minimal](http://dool.in/) — SRP for commits
- [Git commit hygiene](http://dool.in/2022/05/13/git-commit-hygiene.html)
  — rebase/squash, clean linear history
- [Git public vs private history](http://dool.in/2022/01/30/git-public-vs-private-history.html)
  — public history as an asset
- [tasteful-commits gist](https://gist.github.com/doolin/32d0430388405765e508c150831c4ac8)
  — commit message conventions
