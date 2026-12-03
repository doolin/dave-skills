---
name: split-repo-migration
description: The general process for moving a body of work (a course, a tool, a site) out of one repository into a new one with its own resident agent, and retiring the source copy one unit at a time after each unit has been compared from both sides. Covers the rulings and phases, the freeze, carrying history, tickets and governing documents, the per-unit comparison the target writes and the source cross-checks, the per-unit retirement, the remainder in one pass, and the moved-ticket table. Use when planning or running a split, or when asked to compare or retire a moved unit. Repository-specific steps belong in a skill committed in the source repository.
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
   keeps (a link, a tab), CI and attestation. One more covers every
   unit: what a comparison finds in the source and not in the target
   is carried, and leaving it behind needs a ruling of its own. Asked
   once here, it is not asked again for each unit.
1. **Spike** on a throwaway tree: build the hardest unit and one of each
   other kind in the target's shape. Output is a go or a conditional
   no-go and corrections to the later phases. A question the spike
   cannot answer stays open on the ticket; it does not become an
   assumption.
2. **Provision** the target to its family's standard (AGENTS.md,
   `.development/` full form, hooks, gate, CI) with one placeholder
   page taken through build, test, serve and a deploy dry run. The
   allow rules both agents need are written here, before the first
   comparison: one unit's comparison is about sixty read-only commands,
   and each one without a rule is an approval given by hand.
3. **Lift.** The freeze starts here. Extract history, then one ticket
   per unit, each green on its own. Carry documents, tickets, the
   source agent's memory and the source's checks. Before any unit is
   retired, the target takes a record of every page and commits it
   (see "Page records").
4. **Cutover.** The target serves and deploys; public addresses do not
   move; the source links out.
5. **Retire** the source copy one unit at a time, each after its
   comparison and its own green light. See "Retiring a unit".
6. **Finish the target.** The move is not finished when the source
   closes its retirement. The target still holds lines owed on its
   comparison tickets, changes that left every test green, references
   that point back at the source, and tools the source had and the
   target lacks. That work is an epic of its own (eighteen tickets in
   one move), and its exit is: every owed line done or ruled on,
   nothing in the target reads the source, and the copies kept for
   reference are deleted.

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
  new. Ids inside carried text stay the source's. The frontmatter is
  the exception: tools read those fields, so document and ticket
  numbers there are translated to the target's at the carry.
- **Governing documents** (PRD, ADR, design) are copied under the
  target's numbering, with the originals kept unchanged in the archive.
  The source's copies get status `Transferred`, a change-log line and a
  banner pointing at the target; their requirements are not edited.
- **The source agent's memory.** The target cannot read it (fact 1),
  so it is an item of the plan with a ticket in the source: copies of
  each note about the moved work, put where the target can read them,
  sorted into what only the target needs, what both keep, and what
  moves with a later unit. The target checks each note against its
  own code before writing it down, in its own paths, and the source
  deletes its originals after that. Left unplanned, it shows up as an
  owed line on every comparison ticket.
- **The source's checks.** List every lint, gate and CI step in the
  source that read the moved files. Each gets a counterpart in the
  target or a ruling that it is dropped. T5 asks the same question
  unit by unit; a check that covered all the units at once (a template
  lint, a version check) belongs to no unit and is found late.

## Page records

A record is what a page shows, captured by the target from its own
build: the content region's text, a digest of each canvas, the
console, the dimensions. It is what the target compares itself with
after a removal (retirement step 7), and it is what makes a removal
safe when a comparison ticket is waived or follows behind.

- **Committed before any green light.** A unit removed before its
  comparison exists can still be answered for if its record is already
  in the target's history. Make "records committed" the condition for
  the first green light.
- **Two takes before a record is trusted.** Take each record twice and
  compare. A page that draws from `Math.random`, or is captured before
  layout has finished, gives two different records; it needs a seed or
  a longer wait first. In one move a third of the pages did.
- **Say what a record cannot show.** A record taken at load shows that
  the page loads and draws its first view. Tabs and slides need a pass
  that clicks through them, and a drag is in no record.
- **Text and digests, not images.** A SHA-256 of each canvas compares
  as well as a screenshot and costs nothing in git; a deck's slides as
  images are megabytes.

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
  (fact 7). Read coverage file by file as well: a test file can be
  green and run none of its module, when it calls only the helper
  functions the file exports and never the class.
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
  - **One list, one run.** Past a few units, keep the changes as a
    list (file, text to find, replacement, test command) and have a
    tool make each, run its tests, print a table and restore from
    git. In one move about one change in four left every test green.
- **T8. Record the method**: the commands, the exclusions, and both
  trees' branch and state (clean, level with origin). The source's
  step 3 depends on knowing what the search left out.

T1 to T4 need the source's copy and are done before the unit is
removed, or afterwards against the commit recorded at the green light
(retirement step 1). T5 to T8 are about the target and can follow a
removal.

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

0. **Pick a unit nothing else loads.** Before choosing the next unit,
   list what imports each candidate's code and what links into it:
   other units, decks, symlinks, specs that enumerate units. A unit
   whose modules other units import cannot leave whole; its shared
   core stays until the last user goes, so units nobody imports go
   first. One inventory of all candidates at once costs less than
   finding the dependency mid-removal. The search is for each
   candidate's import path, in both repositories; a search for its
   spelling finds mentions and misses imports.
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
   A glob that still matches files whose tests left is the same trap;
   narrow it to the files that stay. Read the coverage report before
   the code goes, since a removed spec may have been the only cover
   for shared code. Configuration the code still needs to load stays:
   an import alias leaves with the code if any remaining file, or a
   test that loads every module, imports through it. An example that
   lists the units by exact value leaves here too, since the code
   commit would turn it red; the address spec brings it back shorter.
   Specs that covered shared code only through the unit are repointed
   at something that stays, in this commit, and seen red.
4. **Code next**, in its own commit: the unit's directory, its
   controller and template, its entry in any table held in code, and
   its import pin. Code the unit imports from another unit stays.
   Where the coverage floor is line-level across the whole application
   (a 100% Ruby gate), a server-side unit's spec and code cannot leave
   apart: either alone breaks the floor or the suite. They leave
   together, and the commit says why.
5. **The address spec last**, in its own commit: the address behaves
   as decided in step 2, and the navigation lists the remaining units
   by exact value. See it fail against the previous commit's code
   first, then restore the tree and check `git status`. When the whole
   page leaves next, skip it for the unit and write one spec for the
   page's own removal instead.
6. **Leave other units' files alone.** A passing mention of the
   retired unit in another unit's frozen text leaves with that unit.
7. **The target checks itself, before against after.** Nothing in the
   target should change, so the check is the target against its own
   before record (the captures from cross-check step 7), not against
   the source. How the target proves it no longer reaches into the
   source is the target agent's to decide.

### The short cross-check

A green light can waive the target's comparison ticket ("the target
can follow behind from the history"). The source still runs the cheap
half before removing: diff every file of the unit against the target's
copy, and capture both pages with the target's own capture tool, so
the source's capture and the target's before record have the same
format and compare byte for byte. Expect chrome differences (a site
bar over the region, a one-pixel offset) and identical text, canvas
data and console. To check that whole directories moved, compare git
blob hashes (`git ls-tree -r` on both sides): one command per side
answers what dozens of diffs would.

### The remainder in one pass

Once the remaining units no longer need comparing one at a time, they
can leave on one green light, in commits by kind, each gated:

1. Teach the reference checker about moved tickets first (below).
2. Tests of the client-side code, with any spec repointed off the
   unit's code.
3. The page that serves the units, its route, its navigation link and
   their specs together. Screenshot baselines that show the navigation
   change with it; look at the difference image, then refresh them.
4. Anything that links into the code (decks, symlinks) before the code
   it links to, so no commit holds a dangling link.
5. The client-side code, its pins and aliases.
6. Vendored assets and their tooling, with their specs.
7. Documents and papers the target holds copies of.
8. The live tickets, with the moved-ticket table.
9. Standing documents that used the material as their examples, then
   close the retirement ticket.

Open questions the plan left for the green light are answered by it at
their recommendations; write that down, open to correction.

### Moved tickets

Live tickets carried to the target are removed from the source once
their work has left, and about as many citations of them remain in done
tickets and governing documents, which are never edited. Keep a table
in the source (`.development/MOVED.md`: source id, target id, title) and
have the reference checker count an id in its first column as resolved.
A citation then leads to where the ticket went instead of reading as
broken. Check the carried copies first: the target has each one, and
no source commit touched them after the carry.

## Non-negotiables

- Nothing is deleted from the source without an explicit green light
  for that unit, recorded with its date on the retirement ticket.
- No unit gets a green light before the target's record of its pages
  is committed.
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
  passes after each, except where the coverage floor makes that
  impossible (step 4); that commit says so.
- Nothing the source keeps loses a dependency: check what stays (the
  editor, the pages, the deck system) against every removal before it
  is committed.

## Traps

- **A search over the source finds its own history.** A search across
  the source lists every finished ticket for the unit; exclude
  `.development/` for the code sweep and read the governing documents
  separately (step 3).
- **Copies kept for reference read as the target's own.** A target
  that keeps exact copies of the source's files for reference finds
  the source's text when it searches itself. "Identical to the kept
  copy" also gets read as "runs", and a kept spec runs nowhere. Map
  every example in the kept copies to a running one by what it
  asserts, port the ones with no running form, then delete the copies.
  One such map found 17 examples with no running form, a whole check
  among them.
- **The other tree moves under the reader.** Once the source starts
  removing, a path read from its working tree may be gone or changed.
  Read it at a commit (`git -C <source> show <sha>:<path>`). After the
  source closes, read its last commits too: they remove what belonged
  to no unit (a vendored library, a version check, documents), and the
  target learns what it now lacks from them.
- **A task that had a spec becomes a script that has none.** A rake
  task or job in the source was covered by the source's suite. Ported
  as a script, it is covered by nothing unless its logic is put in a
  class a spec can reach, with the script left as a few lines.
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
- **A gate that fails everywhere at once is the environment.** Hundreds
  of unrelated failures with "database is locked" mean another suite
  (a profiler run, another session) holds the test database; find the
  holder (`lsof`), wait for it, rerun. A run that takes many times its
  usual length with browser examples failing means the machine slept;
  rerun the failures alone, then the gate. Neither is a reason to doubt
  the removal.
- **A consent token can expire while its approval waits.** If commits
  are gated by a short-lived token, an approval left open past its
  lifetime refuses the commit; rerun the same commit for a fresh
  approval rather than overriding.
- **Carried tickets cite the source's documents by the source's
  numbers.** The translation table resolves them; the target fixes
  them in its own tickets. In frontmatter they are fixed at the carry
  (see "Live tickets"), since tools read those fields.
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

T7's list-and-run tool and the page-record capture exist in one target
repository (`bin/see-red` and `bin/capture` in aiml). Neither is
general yet.
