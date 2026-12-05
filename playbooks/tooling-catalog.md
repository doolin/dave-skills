# Tooling catalog

A cross-project index of the tools and skills available to Herman's
agents, so they're reachable everywhere instead of rediscovered per
project. One line each: **name → when to reach for it → model class**.

Model class is the *minimum* that does the job well: **Haiku** for
mechanical/lookup, **Sonnet** for ordinary judgment, **Fable-class** for
ambiguous design/orchestration calls. "any" means it's a plumbing tool
the class doesn't matter for.

One mark says how an entry is reached (checked 2026-11-29 against
`~/.claude/skills/`):

- **[slash only]** — installed, with `disable-model-invocation: true`.
  It does not appear in an agent's skill list and the Skill tool
  will not load it. It runs when `/<name>` is typed, or the agent
  reads the skill's `SKILL.md` and follows it by hand.

An entry with no mark is in the agent's skill list.

A dave-skill is installed by an absolute symlink from
`~/.claude/skills/<name>` to `~/src/dave-skills/skills/<name>`. A
skill this catalog names that no session has is missing its link:
make the link, do not mark the entry.

---

## Orchestration & subagents

- **Agent** → delegate a scoped sub-task or fan-out search to a fresh
  context (Explore for read-only search, Plan for design, general-purpose
  for multi-step). Reach for it when a job would flood the main context
  or splits into independent parallel work. A background agent's
  Bash calls prompt the operator just as the lead's do. Before
  dispatch, check every command shape the brief invites against the
  allowlist; route text search to the file tools, create the agents'
  folders yourself, and have them return data in their reply rather
  than write files (`operation-map-from-topos.md`, "Fanning out
  readers"). → any (picks its own class)
- **Workflow** → deterministic multi-agent orchestration (loops, fan-out,
  pipeline/parallel stages, adversarial verify). Use for comprehensive
  sweeps, audits, migrations, or anything one context can't hold. ONLY
  when the user explicitly opts in. → Fable-class to author the script.
- **TaskCreate / Get / List / Update / Stop / Output** → track or run
  background work as discrete tasks; check progress and collect output.
  Reach for it on multi-step jobs worth a visible checklist. → any
- **EnterWorktree / ExitWorktree** → isolate file-mutating work in a
  throwaway git worktree so parallel agents don't collide. Costly setup;
  use only when something actually writes in parallel. → any
- **playbooks/parallel-worktree-dispatch.md** → read BEFORE dispatching
  two or more worktree agents at once: the ten facts that lose work
  (agents can't commit, absolute paths bypass the worktree, creation
  fails silently above ~5, bases lag main, same-EOF appends collide),
  the brief's standard block, and the verify-then-integrate cycle.
  → Fable-class orchestrates; the agents it briefs are Sonnet/Haiku
- **EnterPlanMode / ExitPlanMode** → enter read-only planning, then
  present a plan for approval before editing. Use for non-trivial changes
  the user should sign off on first. → Sonnet+

## Scheduling & notification

- **schedule** (skill) / **CronCreate / Delete / List** → create/manage
  cloud agents that run on a cron schedule (or a one-time future run).
  Reach for it for recurring or deferred automation. → Sonnet+
- **loop** (skill) → run a prompt/slash-command on a repeating interval
  in THIS session (polling, babysitting). Not for one-offs. → any
- **Monitor** → block until a shell condition becomes true (wait on CI, a
  deploy, a queue) without burning turns polling. → any
- **PushNotification** → ping the user out-of-band when long work
  finishes or needs a decision. → any
- **RemoteTrigger** → fire a registered remote trigger/webhook. → any

## Web & research

- **WebSearch** → fan-out queries for current/external facts. Never
  answer LLM/pricing/API questions from memory — search. → any
- **WebFetch** → pull and read a specific URL's content. → any
- **deep-research** (skill) → multi-source, adversarially-verified, cited
  research report. Narrow the question first (ask 2-3 clarifiers if
  vague). → Fable-class for synthesis.

## Code review & quality

- **code-review** (skill) → review the current diff for correctness bugs;
  effort low→ultra (ultra = multi-agent cloud). User-triggered/billed.
  → Sonnet+ (ultra is its own fleet)
- **simplify** (skill) → apply reuse/simplification/efficiency cleanups to
  changed code. Quality only, no bug hunting. → Sonnet
- **security-review** (skill) → security pass over pending branch changes.
  → Fable-class
- **run** (skill) → actually launch the app and observe a change
  working. Use before claiming something works. A separate **verify**
  skill (confirm a fix/PR) was listed here; it was not in the session
  skill list on 2026-11-29. → Sonnet
- **watch-ci** (skill) → watch the latest GHA run on the branch until it
  finishes; launch in background right after every push. → any
- **pr-watch-check** (skill) → watch ALL checks on the branch's PR, then
  keep watching until it merges/closes — one background task covers the
  checks→merge arc; prefer over watch-ci whenever a PR is open. → any
- **playbooks/rubocop-cleanup.md** → read BEFORE adding RuboCop to a
  Ruby repo or working down a `.rubocop_todo.yml`: config first, one
  commit per cop, 100% line+branch coverage before any Metrics
  refactor, specs and code in separate commits, before/after output
  compared from a baseline worktree. → Sonnet executes; Fable-class
  for the config policy and refactor design
- **mece-review** (skill) → check a doc/category set for overlap and gaps
  (Mutually Exclusive, Collectively Exhaustive). → Sonnet+
- **document-drift** (dave-skill) **[slash only]** → audit a repo for stale docs: broken
  cross-refs, outdated lists, orphaned mentions, doc-vs-code drift.
  Produces a report + optional fixes. Ideal after a big change. → Sonnet

## Commits & engineering discipline

- **tasteful-commits** / **commit-message** (skills) → craft well-formed
  commit messages (52-57 char imperative summary, why-not-what body,
  co-author trailer). → any
- **extractable-commits** (skill, user-level) → decide commit BOUNDARIES:
  split a session's mixed work so each reusable unit (tool, harness, fix,
  lesson) is its own cherry-pickable commit. Pairs with the above for
  wording. → Sonnet+
- **shell-hygiene** (skill, user-level) → run Bash cleanly/autonomously:
  operate from the working dir without cd-ing into it, scope dir changes
  to a subshell, remember env never persists across calls (cwd does),
  prefer self-locating gate wrappers. Parameterized by project. → any
- **software-engineering** (skill) → principles for atomic, minimal,
  meaningful changes; commit hygiene, public vs private history, testing.
  → reference, any
- **software-development-workflow** (dave-skill) → the collaborative
  dev cycle from requirements to CI-green PR; shared dev/Claude
  responsibilities. → reference, any
- **hooks/bash-policy.sh** (dave-skills hook) → stop a command shape the
  operator has ruled out BEFORE it runs: `git commit -F`, python
  one-liners, heredoc writes, `--amend` on a pushed HEAD, `db:` tasks.
  Register it on `PreToolUse`/`Bash` and write the rules in the repo's
  `.claude/bash-policy.rb`; reach for it when a rule is living in agent
  memory as "never do X". → Sonnet to add a rule, any to run
- **fewer-permission-prompts** (skill) / **update-config** (skill) →
  mine transcripts for a safe allowlist / edit settings.json (perms,
  hooks, env, automated behaviors). Reach for "from now on when X". → any

## Session & project management

- **operator-review-page** (dave-skill) → when work waits on more than
  a handful of calls only the operator can make (merges, source
  disagreements, inferences, spellings, placements): one local page,
  a card per call with verbatim evidence and choices. The answers come
  back as a decisions file for a tested apply command. Not for one
  question (ask it). → the lead writes the items; the command fills
  the page
- **pause-session** (dave-skill) → before stepping away, record the
  resume point on the thread the work advances. In a full-form
  `.development` repo (dbb) the active ticket file is the thread:
  update its `## Next` in place, and there is no `next.md`. In the
  light form, write a `threads/` file plus the `next.md` index.
  → Sonnet
- **self-host-development-light** (dave-skill) **[slash only]** → lightweight markdown
  project management in `.development/` (backlog, planning, todo,
  roadmap, saved plans). → any
- **next-ticket** (dave-skill) → next available ticket id for the current
  repo; auto-detects the prefix (DBB/CSL/OC/...) from `.development/`, so
  one skill serves every Straylight repo. → any
- **prd-trace** (dave-skill) → derived PRD → requirement → ticket map
  from ticket `links:` (`PRD-0001 FR-004`); shows requirements with no
  ticket yet (the next-ticket pointer) and tickets citing a PRD with
  no requirement. `--table` for Appendix D, `--json` for the graph.
  Full-form `.development` repos. → any
- **gem-update** (dave-skill) → Ruby gem stewardship pass: buckets
  outdated gems patch/minor/major, batch-applies patch bumps, runs the
  bundler-audit/brakeman/rubocop/rspec gauntlet. Any Ruby/Rails repo. → any
- **clean-worktrees** (skill) → remove integrated agent worktrees and
  their branches; run at session close or after worktree waves. → any
- **linear-walkthrough** (dave-skill) → build a structured Showboat code
  walkthrough (read source → plan → annotated, verified snippets).
  → Sonnet+

## Frontend & visualization

- **frontend-design** (skill) → distinctive, production-grade UI that
  avoids generic "AI slop"; commit to a bold aesthetic. The web-viewer
  work used this. → Sonnet+
- **html-color-swatches** / **terminal-color-swatches** (dave-skills) →
  render a palette for review — standalone HTML page (browser) or ANSI
  truecolor swatches (terminal). → Haiku
- **tab-strip-navigation** (dave-skill) → before adding a tab tier, a
  section's sub-sections, or a switcher above a strip: one `<nav>` per
  tier, current tab per tier, child tiers rendered by the parent, panel
  tabs kept apart, request specs per tier. Reference: dbb. → Sonnet+
- **hex-review-tiles** (dave-skill) → before a terrain harvest by
  agents, a terrain checklist, or a page that sets a program's reading
  of a hex map beside the print: one 2× tile per hex, the print
  untouched beside a legend (outline, sides A–F, neighbours), with
  metadata mapping tile pixels back to the sheet. Reference:
  silver-bayonet `tools/terrain.rb tiles`. → any to run; Sonnet to
  port to a new map's graph
- **DesignSync** → sync a claude.ai design system into the project (read
  the `/design-sync` skill before using). → Sonnet+

## CI/CD & infra (Ruby/AWS/Solana stacks — see dave-skills)

- **cicd-golden-pipeline** **[slash only]** → reusable GHA pipeline with NIST SSDF / EO
  14028 / OMB compliance: secrets scan, SBOM, OSCAL, provenance, S3,
  Solana attestation. → Fable-class to adapt
- **inventium-cicd-pipeline** **[slash only]** → house check/attest/deploy pipeline shape
  for adding/standardizing an Inventium repo. → Sonnet
- **solana-cicd-hash** **[slash only]** / **deploy-commit-sha**
  **[slash only]** / **add-build-sha** → attest a CI run on Solana;
  surface the deployed commit SHA on a page. → Sonnet
- **update-actions-node-version** **[slash only]** → bump GHA to newer Node when
  deprecation warnings appear (pinned SHAs, Node24 workaround). → Haiku
- **clubstraylight-lambda** **[slash only]** /
  **clubstraylight-tech-debt** **[slash only]** /
  **add-database-backup** / **add-shamrock-link** → clubstraylight AWS
  Lambda app creation, infra tech-debt tracking, and site-specific
  add-ons. → Sonnet
- **new-gem** / **close-ticket** / **commit-spike** / **add-shamrock-link**
  → Ruby project bootstrap and ticket/workflow helpers. → Sonnet

## Notebooks & integrations

- **NotebookEdit** → edit Jupyter notebook cells. → any
- **mcp__claude_ai_Gmail / Google_Calendar / Google_Drive** →
  authenticate, then read/act on the user's Gmail, Calendar, Drive.
  Absent in headless/cron runs (interactive auth). → any

---

Related: `map-digitization.md` (the scan→SVG→graph method this catalog
sits beside). The deferred tools above load via `ToolSearch` with
`select:<name>` before first call.
