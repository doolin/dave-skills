---
name: split-repo-migration
description: Move a body of work (a course, a tool, a site) out of one repository into a new one with its own resident agent, and retire the source copy only after each unit has been compared from both sides. Covers the rulings and phases, the freeze, carrying history, tickets and governing documents, the per-unit comparison ticket the target writes and the source cross-checks, and the held retirement ticket. Use when planning or running a split, or when asked to compare a moved unit before the source deletes it. Reference run: dbb → aiml (dbb DBB-0647, ADR-0016, DBB-0656; aiml AIML-0036).
---

# Split-repository migration

A body of work leaves a repository it shared with unrelated work and
gets a repository, a ticket prefix and an agent of its own. The move
copies; it does not delete. The source copy is frozen, the target's copy
is the one that changes, and the source deletes its copy only after
every unit has been compared, each difference ruled on, and an explicit
green light given for the deletion itself.

Two agents take part, one resident in each repository. Each writes only
in its own tree and reads the other's.

## The eight facts that shape it

1. **Agent identity is keyed by directory.** AGENTS.md and project memory
   belong to a path, so a second agent needs a second repository. Memory
   does not follow the code: rules that matter go into the target's
   AGENTS.md and `.development/` first, memory copies second
   (`~/.claude/playbooks/project-rename.md`).
2. **Two copies stay equal only while one is frozen.** From the lift
   onward, a change made in the source is lost to the target. No work on
   the moved material happens in the source; it is all done in the
   target. The freeze is checked for each unit, not assumed (target
   step T1).
3. **The why lives in history and tickets.** Code comments cite source
   tickets and commit messages carry the reasons. `git filter-repo`
   carries the commits; done tickets travel as a frozen archive; live
   tickets are re-minted with a translation table.
4. **Deletion is a separate decision, held.** A ruling on a plan is not
   permission to delete. Retirement gets its own ticket, held until an
   explicit green light, recorded with its date.
5. **Comparison is per unit, and from both sides.** One lesson, deck or
   module at a time. The target writes the comparison; the source
   cross-checks it independently before citing it. Two readings that
   agree are evidence; one reading confirmed by its author is not.
   A unit is more than the files that carry its name: it reaches the
   modules it imports, and code several units share is compared once,
   as a unit of its own, before the units that use it.
6. **Each repository writes only its own tree.** The other is read-only:
   read rules in each repository's `.claude/settings.local.json` for the
   other's path, and nothing that commits, checks out or writes there.
   A tool run against the other tree has its output sent elsewhere.
7. **A check that cannot fail shows nothing.** A canvas blank in both
   copies compares equal and says nothing about drawing. A test that
   has never failed has not been shown to test anything. Say what each
   check could and could not show.
8. **Rendered pages differ in chrome by design and in content not at
   all.** Compare the content region; expect the surrounding page to
   change with the new site.

## Phases

The shape is `~/.claude/playbooks/framework-migration.md`'s: rulings,
a spike, a thin end-to-end slice, then volume, retirement last.

0. **Rulings.** Each recorded on the move ticket with its date: target
   repository and prefix, resident agent, serving model, layout,
   history, ticket policy, which live tickets move, what the source
   keeps (a link, a board tab), CI and attestation. In the reference
   run, M1 to M10 on DBB-0647.
1. **Spike** on a throwaway tree: build the hardest unit and one of each
   other kind in the target's shape. Output is a go or a conditional
   no-go and corrections to the later phases. A question the spike
   cannot answer stays open on the ticket; it does not become an
   assumption.
2. **Provision** the target to its family's standard (AGENTS.md,
   `.development/` full form, hooks, gate, CI) with one placeholder
   page taken through build, test, serve and a deploy dry run.
3. **Lift.** The freeze starts here. Extract history, then one ticket
   per unit, each green on its own. Carry documents and tickets.
4. **Cutover.** The target serves and deploys; public addresses do not
   move; the source links out.
5. **Retire** the source copy: a separate ticket, held. Specs leave
   before code, and the coverage report is read between them, since a
   moved spec may have been the only cover for shared code.

## Carrying history, tickets and documents

- **History.** `git filter-repo` on a fresh clone of the source. The
  path file lists each path twice: bare to select it, `old==>new` to
  rename it into the target's layout. A file of rename lines alone
  selects nothing. Provision the target first, then merge the extracted
  history in: `main` has two roots and one merge, and the freeze starts
  at the lift rather than at provisioning.
- **Done tickets** stay in the source's `done/` (other tickets cite
  them) with a frozen copy in the target under
  `.development/archive/<source>/`, outside the ticket directories so
  the target's tools see one prefix. Check that against each tool: in
  the reference run `next-ticket` scans every subdirectory of
  `.development/`, found both `AIML` and `DBB` once the archive
  landed, and stops until it is given `--prefix=AIML`. aiml's
  AGENTS.md now requires the flag on every call. A target that wants
  no such rule keeps the archive outside `.development/`.
- **Live tickets** are re-minted under the target's prefix with a
  "Formerly DBB-NNNN" banner and their text unchanged. A translation
  table (`.development/archive/<source>/CARRIED.md`) maps old ids to
  new. Ids inside carried text stay the source's.
- **Governing documents** (PRD, ADR, design) are copied under the
  target's numbering, with the originals kept unchanged in the archive.
  The source's copies get status `Transferred`, a change-log line and a
  banner pointing at the target; their requirements are not edited.

## The per-unit comparison

### Target side: the comparison ticket

The target files one ticket per unit (AIML-0036 for forward
propagation), written to be read from both repositories: every path is
given from each repository's root, and both commits compared are
recorded (`dbb ba5cbe2` against `aiml 56dc23a`).

Its body has four lists:

- **Identical**: a table of source path against target path, each
  checked with `diff`.
- **Carried with intended changes**: what changed and why (a ticket's
  id and banner, a spec's selector rewritten for the new markup, an
  importmap generated instead of pinned).
- **In the source, not in the target's served tree**: numbered, each
  with an acceptance criterion asking for a ruling, either carried
  (a ticket or a commit) or left behind on purpose (written on the
  ticket with its date).
- **In the target, not in the source** (a page spec written for the
  new site, the unit's line in the target's navigation file), so the
  source can tell an addition made on purpose from an accident.

It also records what was not compared, and asks that the unit's source
files stay until the rulings are made, since they are read from the
source's copies.

### Target side: what stands behind the lists

The lists are only as complete as the search that filled them. Each
step gives what it would have caught in the reference run. The
comparison ticket records which steps were done; the steps are lettered
T so the source's numbered steps below keep their numbers.

- **T1. Check the freeze held.** List the source's commits since the
  lift that touch the unit's paths and the paths it imports (`git -C
  <source> log --oneline --since=<lift date> -- <paths>`). No commits
  is the pass; record the command and the date. For forward
  propagation the list was empty when run on 2026-11-29, after the
  ticket was filed.
- **T2. Sweep by the unit's spelling.** Every tracked file that
  mentions the unit, in every spelling, in both repositories (24 in
  each for forward propagation).
- **T3. Follow the imports.** A search for the unit's spelling finds
  the files that mention it and misses what it depends on. The forward
  propagation engine imports five `activation_functions` modules
  (`sigmoid`, `tanh`, `relu`, `leaky_relu`, `softmax`), and AIML-0036
  compared none of them. List every module, stylesheet, image and data
  file the unit's code and template load. Each is compared here, or
  the ticket cites the comparison of the shared unit that owns it.
- **T4. Close the lists.** Every file from T2 and T3 lands in one of
  the lists, or is marked as belonging to another unit, with that
  unit stated. The counts add up to the sweep's. AIML-0036 found 24 files
  and placed fewer: `toy_network.js` and two other lessons' templates
  mention forward propagation and appear in no list. A file left
  unplaced is a file nobody ruled on.
- **T5. Look where the unit's directory ends.** What a unit needs is
  often held in a file that belongs to the whole application. One line
  in the ticket for each, even when the line says "none":
  - test configuration and coverage thresholds (dbb held this engine
    to 99% lines; aiml's floor for the whole tree was 88%);
  - lesson or module data held in code (a controller's table of
    titles, units, positions and descriptions);
  - import pins and preload;
  - lint and CI steps that covered the unit;
  - every address the source serves for the unit, each requested from
    the target and its status recorded;
  - deployed copies, compared object by object with the target's
    build;
  - design notes, spike documents and audits that discuss the unit;
  - rules about the unit in the source's AGENTS.md and project memory,
    and where each now lives in the target (fact 1).
- **T6. Run the unit's tests in the target** at the compared commit.
  Record the count of tests per file and the unit's own coverage
  figure. Identical bytes show the copy is faithful; a green run shows
  it works where it now lives. The source compares its counts with
  these in step 5. Read the coverage report for files it counts as
  empty: a module of re-exports has no statement to measure, so its
  100% is 0 of 0 and only its tests say anything about it (fact 7).
  In the reference run that was the engine's `activations.js`.
- **T7. See each carried test file fail once.** Change one line of the
  code under test, watch the file's tests go red, restore the line.
  Record the change made and the number of tests that failed. This is
  the non-negotiable below, given an owner and a place to be written
  down.
  - **A change that stays green is a result.** Record it with the
    rest, as a gap in the tests for someone to rule on, and make a
    second change: the file is not seen red until one of them fails.
    In the reference run two of seven changes stayed green (an input
    preset moved, a neuron's radius changed), and both would have
    changed what a learner sees. The source's copy of the tests has
    the same gap, since the files are identical.
  - **End with a restore check.** `git status` clean in the target,
    the diff of the unit against the source empty, and the unit's
    tests green. A restored line that differs by whitespace passes
    the tests and still leaves the two copies unequal; in the
    reference run the diff caught one.
- **T8. Record the method**: the commands, the exclusions, and both
  trees' branch and state (clean, level with origin). The source's
  step 3 depends on knowing what the search left out.

### Source side: the cross-check

The source agent checks the target's claims rather than accepting them,
and looks where the target's method did not.

1. **Re-diff every "Identical" row.** `git diff --no-index --stat` over
   each pair; an empty result is the pass.
2. **Sweep independently.** Brief a read-only agent to list every
   tracked file in the source that mentions the unit, in every
   spelling, and its counterpart in the target. Do not show it the
   target's count; compare the counts afterwards. Then follow the
   unit's imports yourself, from its code and template to the end of
   the chain, and diff each imported file against the target's copy:
   a second reading of T3, which a spelling search cannot give.
3. **Read what the target's method left out.** A search that excludes
   `.development/` skips the governing documents and the archive: diff
   the source's PRD and design documents against the archived copies
   (only the Transferred banner should differ) and check that every
   done ticket for the unit is in the archive, including those whose
   filenames do not mention it.
4. **Verify each "in the source only" item from the source**, at the
   file and line the target cites.
5. **Run both test suites** for the unit and compare counts, with each
   other and with the counts the target recorded in T6.
6. **Measure what the target recorded as unmeasured**, such as the
   unit's own coverage figure in each copy, when it bears on a ruling.
   The target's own figure is the target's to record (T6): it can run
   its tools in its own tree without the trap below about writing
   into the other's.
7. **Render both pages** in one browser at one viewport: full-page and
   content-region screenshots, the region's visible text, any canvas's
   pixel data, and console errors and warnings. Compare text and pixels
   byte for byte, then count differing pixels (`magick compare -metric
   AE`) and look at the difference image before calling a difference
   real. Say which checks were vacuous.
8. **Record the result in the retirement ticket**: one row per unit
   citing the target's ticket and commit, the cross-check's date, what
   agreed and anything found beyond the target's list. The ticket's
   "comparison recorded" criterion stays open until every unit has a
   row.

## Non-negotiables

- Nothing is deleted from the source without an explicit green light
  for that deletion, recorded with its date on the retirement ticket.
- No work on moved material in the source after the freeze.
- Neither agent writes in the other's tree. A request to change the
  other repository goes to its agent, or is left uncommitted for it to
  examine if the change was asked for directly.
- Public addresses do not change in the move.
- Every carried test is seen to fail once in its new home. The target
  does it and writes it on the comparison ticket (T7).
- Every file the sweep finds is placed in a list or assigned to
  another unit (T4).
- Every difference in the third list gets a ruling; none is closed by
  the agent that found it.

## Traps

- **A search over the source finds its own history.** `git grep` across
  the source lists every finished ticket for the unit; exclude
  `.development/` for the code sweep and read the governing documents
  separately (step 3).
- **Copies kept for reference read as the target's own.** aiml's
  `legacy/` holds exact copies of dbb's Rails files, so a search there
  finds the source's text.
- **Running the target's tools writes into its tree.** vitest's JSON
  reporter writes `vitest-results.json` at the root it is given. Run
  with `--reporter=default`, and send coverage to a scratch directory
  with `--coverage.reportsDirectory`. Check `git status` in both trees
  afterwards.
- **Reading a sibling repository prompts on every call** until a
  `Read(//abs/path/**)` rule and read-only git rules (`log`, `status`,
  `show`, `diff`, `ls-files` under `git -C <path>`) are in the reading
  repository's `.claude/settings.local.json`. Permission given in chat
  does not change the tool's rules. The target's comparison also used
  `git -C <path> grep` and plain `diff` between the two trees
  (`Bash(diff *)`); add those with the rest.
- **A search for the unit's spelling misses what the unit imports.**
  The forward propagation engine's five `activation_functions` imports
  mention forward propagation nowhere, so no sweep by spelling lists
  them. Read the import lines (T3, and source step 2).
- **Two renders of the same markup differ at their edges.** A content
  region one pixel taller in one page shifts every edge's
  antialiasing: 0.44% of pixels differed for an identical lesson.
  Compare dimensions and text before reading a pixel count as a
  difference.
- **A canvas the code does not draw yet compares equal.** Report it as
  showing nothing about drawing, and point to the ticket for the
  drawing work.
- **Carried tickets cite the source's documents by the source's
  numbers** (`parent: PRD-0008` where the target's is `PRD-0001`).
  The translation table resolves them; the target fixes them in its
  own tickets.

## Model classes

| Step | Class |
| --- | --- |
| Rulings, retirement plan, the cross-check's judgment calls | Fable or Opus |
| Comparison ticket and target steps T1 to T8, cross-check steps 1 to 7 | Sonnet or above |
| The independent sweep (step 2) | an Explore agent, read-only |

## Owed

AIML-0036 records that one lesson's comparison took about 25 commands
and should become a tool: given a unit key, print the four lists. The
cross-check would reuse it for steps 1 and 2. The tool should also do
T1, T3 and T4: print the source's commits since the lift, follow the
unit's imports, and report any swept file it could not place.

## Reference run

- dbb: DBB-0647 (the move, rulings M1 to M10, inventory, spike
  findings), ADR-0016 (the decision), DBB-0656 (retirement, held; its
  "Comparisons, one lesson at a time" table).
- aiml: AIML-0036 (forward propagation, the first unit compared),
  `.development/archive/dbb/CARRIED.md` (tickets and documents).
