---
name: split-repo-migration
description: The general process for moving a body of work (a course, a tool, a site) out of one repository into a new one with its own resident agent, and retiring the source copy one unit at a time after each unit has been compared from both sides. Covers the rulings and phases, the freeze, carrying history, tickets and governing documents, the per-unit comparison the target writes and the source cross-checks, and the per-unit retirement. Use when planning or running a split, or when asked to compare or retire a moved unit. Repository-specific steps belong in a skill committed in the source repository.
---

# Split-repository migration

A body of work leaves a repository it shared with unrelated work and
gets a repository, a ticket prefix and an agent of its own. The move
copies; it does not delete. The source copy is frozen, the target's copy
is the one that changes, and the source deletes each unit only after
that unit has been compared, its differences ruled on, and an explicit
green light given for the deletion itself.

Two agents take part, one resident in each repository. Each writes only
in its own tree and reads the other's.

This skill holds the process. The paths, file lists and commands for a
particular pair of repositories go in a skill committed in the source
repository, written from the first unit it retires.

## The eight facts that shape it

1. **Agent identity is keyed by directory.** AGENTS.md and project memory
   belong to a path, so a second agent needs a second repository. Memory
   does not follow the code: rules that matter go into the target's
   AGENTS.md and `.development/` first, memory copies second
   (`~/.claude/playbooks/project-rename.md`).
2. **Two copies stay equal only while one is frozen.** From the lift
   onward, a change made in the source is lost to the target. No work on
   the moved material happens in the source; it is all done in the
   target. The freeze is checked for each unit, not assumed (T1).
3. **The why lives in history and tickets.** Code comments cite source
   tickets and commit messages carry the reasons. `git filter-repo`
   carries the commits; done tickets travel as a frozen archive; live
   tickets are re-minted with a translation table.
4. **Deletion is a separate decision, given per unit.** A ruling on a
   plan is not permission to delete. Retirement gets its own ticket,
   held, and each unit's green light is recorded on it with its date.
5. **Comparison is per unit, and from both sides.** One lesson, deck or
   module at a time. The target writes the comparison; the source
   cross-checks it independently before citing it. Two readings that
   agree are evidence; one reading confirmed by its author is not.
   A unit is more than the files that carry its name: it reaches the
   modules it imports, and code several units share is compared once,
   as a unit of its own, and retired after the last unit that uses it.
6. **Each repository writes only its own tree.** The other is read-only:
   read rules in each repository's local settings for the other's path,
   and nothing that commits, checks out or writes there. A tool run
   against the other tree has its output sent elsewhere.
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
   keeps (a link, a tab), CI and attestation.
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
5. **Retire** the source copy one unit at a time, each after its
   comparison and its own green light. See "Retiring a unit".

## Carrying history, tickets and documents

- **History.** `git filter-repo` on a fresh clone of the source. The
  path file lists each path twice: bare to select it, `old==>new` to
  rename it into the target's layout. A file of rename lines alone
  selects nothing. Provision the target first, then merge the extracted
  history in: `main` has two roots and one merge, and the freeze starts
  at the lift rather than at provisioning.
- **Done tickets** stay in the source's `done/` (other tickets cite
  them) with a frozen copy in the target under
  `.development/archive/<source>/`. Check that against each of the
  target's tools: one that scans all of `.development/` for a ticket
  prefix now finds two. Either the tool is given the target's prefix
  every time, written as a rule in the target's AGENTS.md, or the
  archive lives outside `.development/`.
- **Live tickets** are re-minted under the target's prefix with a
  "Formerly <old id>" banner and their text unchanged. A translation
  table (`.development/archive/<source>/CARRIED.md`) maps old ids to
  new. Ids inside carried text stay the source's.
- **Governing documents** (PRD, ADR, design) are copied under the
  target's numbering, with the originals kept unchanged in the archive.
  The source's copies get status `Transferred`, a change-log line and a
  banner pointing at the target; their requirements are not edited.

## The per-unit comparison

### Target side: the comparison ticket

The target files one ticket per unit, written to be read from both
repositories: every path is given from each repository's root, and
both commits compared are recorded.

Its body has four lists:

- **Identical**: a table of source path against target path, each
  checked with `diff`.
- **Carried with intended changes**: what changed and why (a ticket's
  id and banner, a spec's selector rewritten for the new markup, an
  import map generated instead of pinned).
- **In the source, not in the target's served tree**: numbered, each
  with an acceptance criterion asking for a ruling, either carried
  (a ticket or a commit) or left behind on purpose (written on the
  ticket with its date).
- **In the target, not in the source** (a page spec written for the
  new site, the unit's line in the target's navigation), so the source
  can tell an addition made on purpose from an accident.

It also records what was not compared.

### Target side: what stands behind the lists

The lists are only as complete as the search that filled them. The
comparison ticket records which steps were done; the steps are lettered
T so the source's numbered steps below keep their numbers.

- **T1. Check the freeze held.** List the source's commits since the
  lift that touch the unit's paths and the paths it imports (`git -C
  <source> log --oneline --since=<lift date> -- <paths>`). No commits
  is the pass; record the command and the date.
- **T2. Sweep by the unit's spelling.** Every tracked file that
  mentions the unit, in every spelling (spaces, underscores, hyphens,
  camel case), in both repositories.
- **T3. Follow the imports.** A search for the unit's spelling finds
  the files that mention it and misses what it depends on. List every
  module, stylesheet, image and data file the unit's code and template
  load. Each is compared here, or the ticket cites the comparison of
  the shared unit that owns it.
- **T4. Close the lists.** Every file from T2 and T3 lands in one of
  the lists, or is marked as belonging to another unit, with that unit
  stated. The counts add up to the sweep's. A file left unplaced is a
  file nobody ruled on; files of other units that mention this one in
  passing are the usual case.
- **T5. Look where the unit's directory ends.** What a unit needs is
  often held in a file that belongs to the whole application. One line
  in the ticket for each, even when the line says "none":
  - test configuration and coverage thresholds;
  - unit data held in code (a controller's table of titles, positions
    and descriptions);
  - import pins and preload;
  - lint and CI steps that covered the unit;
  - every address the source serves for the unit, each requested from
    the target and its status recorded, and whether it was ever public;
  - deployed copies, compared object by object with the target's
    build;
  - design notes, spike documents and audits that discuss the unit;
  - rules about the unit in the source's AGENTS.md and project memory,
    and where each now lives in the target (fact 1).
- **T6. Run the unit's tests in the target** at the compared commit.
  Record the count of tests per file and the unit's own coverage
  figure. Identical bytes show the copy is faithful; a green run shows
  it works where it now lives. Read the coverage report for files it
  counts as empty: a module of re-exports has no statement to measure,
  so its 100% is 0 of 0 and only its tests say anything about it
  (fact 7).
- **T7. See each carried test file fail once.** Change one line of the
  code under test, watch the file's tests go red, restore the line.
  Record the change made and the number of tests that failed.
  - **A change that stays green is a result.** Record it as a gap in
    the tests for someone to rule on, and make a second change: the
    file is not seen red until one of them fails. The source's copy of
    the tests has the same gap when the files are identical.
  - **End with a restore check.** `git status` clean in the target,
    the diff of the unit against the source empty, and the unit's
    tests green. A restored line that differs by whitespace passes the
    tests and still leaves the two copies unequal.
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
   unit's imports yourself to the end of the chain and diff each
   imported file against the target's copy.
3. **Read what the target's method left out.** A search that excludes
   `.development/` skips the governing documents and the archive: diff
   the source's governing documents against the archived copies (only
   the Transferred banner should differ) and check that every done
   ticket for the unit is in the archive, including those whose
   filenames do not mention it.
4. **Verify each "in the source only" item from the source**, at the
   file and line the target cites.
5. **Run both test suites** for the unit and compare counts, with each
   other and with the counts the target recorded in T6.
6. **Measure what the target recorded as unmeasured**, when it bears
   on a ruling. The target's own figures are the target's to record.
7. **Render both pages** in one browser at one viewport: full-page and
   content-region screenshots, the region's visible text, any canvas's
   pixel data, and console errors and warnings. Compare text and pixels
   byte for byte, then count differing pixels (`magick compare -metric
   AE`) and look at the difference image before calling a difference
   real. Say which checks were vacuous. Keep these captures: the
   target's are its before record for the retirement.
8. **Record the result in the retirement ticket**: one row per unit
   citing the target's ticket and commit, the cross-check's date, what
   agreed and anything found beyond the target's list.

## Retiring a unit

Each unit leaves the source on its own green light, in commits small
enough to revert one at a time.

1. **Record the green light** on the retirement ticket: the words and
   the date, which unit it covers, and that the rest stays held. Note
   the last source commit that holds the whole unit, so the target's
   comparison ticket can cite files by `git show <sha>:<path>` after
   they are gone. A comparison ruling still open at the green light
   stays answerable from that commit.
2. **Decide what the unit's address does afterwards**: an error, a
   redirect to the target, or the source's existing fallback for an
   unknown key. Whichever it is, a spec covers it.
3. **Specs first**, in their own commit, with the test configuration
   that names the unit. A coverage allow-list is the trap: with the
   tests gone and the code still listed, the code measures 0% and
   fails its threshold, so the include line leaves with the tests.
   Read the coverage report before the code goes, since a removed spec
   may have been the only cover for shared code.
4. **Code next**, in its own commit: the unit's directory, its
   controller and template, its entry in any table held in code, and
   its import pin. Code the unit imports from another unit stays.
5. **The address spec last**, in its own commit: the address behaves
   as decided in step 2, and the navigation lists the remaining units
   by exact value. See it fail against the previous commit's code
   first, then restore the tree and check `git status`.
6. **Leave other units' files alone.** A passing mention of the
   retired unit in another unit's frozen text leaves with that unit.
7. **The target checks itself, before against after.** Nothing in the
   target should change, so the check is the target against its own
   before record (the captures from cross-check step 7), not against
   the source. How the target proves it no longer reaches into the
   source is the target agent's to decide.

## Non-negotiables

- Nothing is deleted from the source without an explicit green light
  for that unit, recorded with its date on the retirement ticket.
- No work on moved material in the source after the freeze.
- Neither agent writes in the other's tree. A request to change the
  other repository goes to its agent, or is left uncommitted for it to
  examine if the change was asked for directly.
- Public addresses do not change in the move.
- Every carried test is seen to fail once in its new home (T7).
- Every file the sweep finds is placed in a list or assigned to
  another unit (T4).
- Every difference in the third list gets a ruling; none is closed by
  the agent that found it.
- Specs and production code leave in separate commits, and the gate
  passes after each.

## Traps

- **A search over the source finds its own history.** A search across
  the source lists every finished ticket for the unit; exclude
  `.development/` for the code sweep and read the governing documents
  separately (step 3).
- **Copies kept for reference read as the target's own.** A target
  that keeps exact copies of the source's files for reference finds
  the source's text when it searches itself.
- **Running the target's tools writes into its tree.** Test reporters
  and coverage write files at the root they are given. Send them to a
  scratch directory and check `git status` in both trees afterwards.
- **Reading a sibling repository prompts on every call** until read
  rules for its absolute path and read-only git rules (`log`, `status`,
  `show`, `diff`, `ls-files` under `git -C <path>`) are in the reading
  repository's local settings. Permission given in chat does not change
  the tool's rules.
- **A search for the unit's spelling misses what the unit imports.**
  Read the import lines (T3, and source step 2).
- **Two renders of the same markup differ at their edges.** A content
  region one pixel taller shifts every edge's antialiasing. Compare
  dimensions and text before reading a pixel count as a difference.
- **A canvas the code does not draw yet compares equal.** Report it as
  showing nothing about drawing, and point to the ticket for the
  drawing work.
- **Carried tickets cite the source's documents by the source's
  numbers.** The translation table resolves them; the target fixes
  them in its own tickets.
- **Moving the source's directory moves the source agent's working
  directory.** A check that renames the source repository to put it
  out of reach is run only while no session is working there.

## Model classes

| Step | Class |
| --- | --- |
| Rulings, retirement plan, the cross-check's judgment calls | Fable or Opus |
| Comparison ticket, T1 to T8, cross-check steps 1 to 7, retirement commits | Sonnet or above |
| The independent sweep (step 2) | an Explore agent, read-only |

## Owed

One unit's comparison takes about 25 commands by hand. A tool that,
given a unit key, prints the four lists, the source's commits since the
lift, the unit's imports and any swept file it could not place would
serve T1 to T4 and cross-check steps 1 and 2.
