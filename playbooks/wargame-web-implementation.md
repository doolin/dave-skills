# Wargame → web implementation

Printed wargame (already digitized to rules text + component art)
→ a browser game with a solitaire bot and CRDT two-player. The
hard part is not the code; it is that **a printed edition may
reproduce an ambiguity, and a program may not**. Every place the
designer was vague becomes a decision someone has to own, and the
decisions outnumber the rules.

Status: stages 1–3 proven on sgp-linebacker-2 (SGP *Linebacker
2*, 1979 — 26 rulings, 11 boxes, 3 tables, 3 scenarios); stages
4–7 surveyed, not yet run to completion. Update when they have.

Reference implementation: `~/src/sgp-linebacker-2` —
`.development/plans/webgame.md` (the wave plan),
`.development/interpretations.md` (the rulings register),
`webgame/src/rules/` (engine).

Prerequisite: the rules must already exist as text and the
components as data. See `map-digitization.md` and
`counter-sheet-digitization.md` for getting there.

## The third register

A digitization project keeps two registers: **deviations**
(departures you chose) and **discrepancies** (contradictions you
found). Software needs a third.

**interpretations.md** — one numbered entry per place the print
does not say enough for a machine to act. Each entry is three
parts: *Print* (verbatim quote + case number, or the nearest
thing the print does say), *Question* (what an implementer cannot
resolve), *Ruling* (what the engine does, concrete enough to code
from). Plus **Concern** where the ruling strains the text.

Four properties make it work:

- **Numbered `R<n>`, cited from code and tests.** A test is named
  for the ruling it proves. Changing a rules argument touches one
  register entry and the tests that grep to it.
- **Defaults, not verdicts.** The header says the operator may
  overturn any entry and the engine must then change. This is
  what keeps an agent from quietly legislating.
- **Concerns are mandatory.** An agent told "implement as
  written, but flag internal tension" surfaces the weak rulings
  instead of smoothing them. On Linebacker 2 this caught two
  (R9 extends a setup clause to every night; R11 denies the F-111
  an action the print grants it).
- **Silence gets an anchor.** "The print says nothing" is an
  argument from absence. Make the entry cite the nearest thing it
  *does* say, so a cold reader can check the gap is real.

Expect roughly one ruling per two pages of rules text.

## The print-only rules reader

Keep one agent whose whole context is the game as printed: the
rulebook, the player aid cards, the charts, tables, examples of
play, scenario cards and errata. It is forbidden the engine, the
data transcriptions, the tests, the rulings register, tickets and
notes, and it has file reading and finding as its only tools: no
shell, no web, no recall of other games.

Why: the orchestrator and every engine agent carry the project's
own earlier readings, in the register and in the code, and argue
from them. On Silver Bayonet (R59, mortars) that led the owner to
two rulings that a print-only reading contradicted in one pass:
12.3.1 says a mortar takes a fire marker "only when it is used for
Offensive or Defensive Bombardment or Maneuver Combat Support", so
not for attacking. Work was built on the wrong reading and
reverted. The owner's own check, NotebookLM over the same PDFs,
had it right, for the same reason: it had read only the print.

How it is used:

- **Ask before ruling.** Every "what do the rules say" question
  goes to the reader before a ruling is proposed, made or changed.
- **Ask blind.** Give it the situation and the question, never a
  hypothesis, the engine's behavior, or anyone's leaning. An
  agent handed a hypothesis returns it confirmed.
- **Fix the answer's form.** The answer first (yes, no, or "the
  print does not say"); every bearing passage verbatim with
  section and page; each step of reasoning marked stated or
  inferred; any text that cuts the other way; what the print is
  silent on; a confidence level and what it did not read.
- **Silence and conflict are answers.** "The print does not say"
  and "these two passages conflict" are what turn a hidden default
  into a question for the owner. On its second question the
  Silver Bayonet reader separated what was printed (a declared
  mortar may bombard) from what was not (whether it then attacks
  at Final Fire), which no engine agent had done.
- **Give it real paths.** List the PDFs by path and give it a
  file-finding tool; without one the first run read the rulebook
  and missed every player aid card.
- **Report both sides apart.** To the owner: the reader's answer
  with its quotes, then separately what the engine and register
  do. The register cites the reader's quotes.

Reference: `~/src/silver-bayonet/.claude/agents/rules-as-printed.md`.

## The facts that shape the pipeline

1. **Tables carry rules in their ink.** Linebacker 2's "only the
   four boxed-in results are valid" names a rule that exists
   nowhere but as a heavy line drawn on the CRT — absent from
   every text source and from the LaTeX transcription.
2. **A count in prose is the checksum for a drawing.** The print
   said *four*; the scan's box enclosed four cells. That
   agreement is the proof you read the ink right.
3. **The same convention on a neighbouring table may mean
   nothing.** The Air-to-Air CRT carries a box of the same kind
   enclosing six cells, which no rule references. A drawing
   convention is not self-documenting — count, then check the
   count against the text, then log a discrepancy if they differ.
4. **The components settle what the rules contradict.** Two
   victory ladders that cannot both be tracked were resolved by
   the map itself: a single signed track reading NV 9…0…9 US.
   Look at the board before ruling on the text.
5. **The counter sheet is a supply ceiling, not a roster.** 192
   F-4 counters against a scenario roster of 182. Where they
   differ the scenario governs; assert the mismatch in a test so
   a later edit trips rather than silently "fixes" it.
6. **Sequence-of-play lists and prose routinely disagree.** The
   list is a summary written once; the prose is where the
   designer was thinking. Prefer the prose, rule it explicitly,
   and say in the Concern what the other reading would change.
7. **Determinism is the multiplayer architecture.** Shared state
   is an append-only action log; state is a fold. No clock and no
   random source inside the engine — dice enter as action
   payloads. Get this wrong and CRDT sync cannot work at all.
8. **Hidden information is a UI concern, not a security one**,
   for two players who know each other. Say so in the README so
   nobody mistakes the relay for a trusted server.
9. **A combat result is stored state still to apply, not a
   dialog.** The engine applies what the rule fixes (the lead
   unit's step loss, its Fatigue) and keeps the rest of the result,
   per hex and affected force, as still to apply; the owner applies
   it with the ordinary actions (lose a step, retreat), the engine
   counting each against the result and the rule's limits, and the
   next combat and the end of the phase are refused while any part
   of a result is not yet applied. One model then serves every
   combat type and bombardment, with no loss picker and no modal
   state. Name it in the rules' words: this fact was first written,
   and the engine first built, as a "debt" one side "owes" and
   "pays", and "PAVN owes one step" read to a player as the reverse
   of what happened (see the non-negotiable on terms below).
   Reference: `~/src/silver-bayonet`
   `webgame/crates/rules/src/results.rs` (Scenario P, R3, R50).
10. **A phase's sub-steps are stored state, one action each.** Where
   the sequence says "declare all, then the other side answers, then
   resolve" (bombardment, then Air Defense Fire), the declarations are
   kept in state, the answer is its own action, and one roll resolves
   them all. Declarations freeze once anything is answered, and the phase
   holds while one is open. Where a fire is allotted and rolled in a
   single action, the other side's answer rides on the allotment as a
   flag and adds its own dice. Reference: `~/src/silver-bayonet`
   `webgame/crates/rules/src/bombardment.rs` (B31–B33).

11. **A game played on paper or in VASSAL is a test of the engine,
   and of itself.** Drive its decoded record through the engine as
   the board shows it. A refused action is applied by override and
   kept; every refusal must be explained in a committed file, by
   session, log entry and rule. The file sorts each refusal into one
   of five kinds: a recorded departure, a known mistake, an
   ambiguity, a card changed since, or a new finding. The test fails
   on an unexplained refusal or an explanation with no refusal. A new
   finding is unverified until a person checks it: the engine is as
   likely to be wrong as the players. On Scenario P, three of four
   "overlong moves" were the engine charging terrain where a road
   crossed the side. Where the record is the truth, compare rather
   than apply: run the engine's own resolution of a phase (recovery,
   say) against what the record did and report each difference, so
   the engine's board never drifts from the record's. Then put the
   engine's reading beside the print for a person to
   calibrate: every hex and side with its computed cost, next to its
   tile (`hex-review-tiles` skill). Reference: `~/src/silver-bayonet`
   `webgame/crates/rules/tests/game_one.rs`,
   `deep_dives/scenario-p/game-1/engine-findings.yml`, and the page's
   Game 1 and Moves views.

## Stages

1. **Read everything first** (Opus). The full rules text, the
   components page, the map, both counter sheets. Do not start
   the register from the rules alone — half the rulings are
   settled by a track or a table.

2. **Open the interpretations register** (Sonnet under a strict
   brief; Opus reviews). Brief it to quote verbatim from the
   faithful transcription layer, never the corrected edition, and
   to add a Concern rather than improve a ruling it doubts.

3. **Static data, transcribed and verified by different agents.**
   Sonnet transcribes from the derived sources (LaTeX, the art
   generators); a *separate* Opus agent verifies against the scan
   at 300 dpi and never sees the transcriber's reasoning. The
   scan wins. Budget the verification — a 130-cell bombing table
   is the expensive one.

4. **Types and phase machine** (Opus, serial, operator-reviewed
   before anything builds on it). This is the fan-out point and
   the whole schedule's bottleneck.

5. **One module per phase** (Sonnet, parallel). See the fan-out
   rule below.

6. **Property tests** (Opus): replay determinism, conservation
   (alive + downed + destroyed = roster), no negative supply,
   the acting seat always has a legal action.

7. **Sync, UI, bots** in parallel off the finished engine. The
   opponent bot for the *planning* side (missions, targets) is
   harder than the reactive side and belongs on the critical
   path.

## Fan-out rule

Parallel agents are safe only where touch sets are disjoint. Two
things make that true:

- **One file per agent, stated in the brief**, including "another
  agent is editing X right now; do not touch it, report the lines
  you need and the orchestrator will apply them."
- **Declare shared helpers before the fan-out.** The skeleton
  names every helper more than one phase needs — hit allocation,
  morale adjustment, score posting — with signatures and stubbed
  bodies. Without this, four agents each write their own.

Shared config files are the exception that still bites: a lint
config or a `package.json` edited by two agents at once. Keep
those for the orchestrator.

## Non-negotiables

- **The engine is pure.** No clock, no RNG, no DOM, no CRDT
  import under the rules directory. A test asserts it.
- **No silent interpretation.** Any behaviour the print does not
  dictate carries an `R<n>` citation in the code.
- **Every name is the rules' own word.** Structs, fields,
  functions, actions, tests, CSS classes, log lines, refusals, page
  text, feature files and rulings use the term the rulebook and
  the player aid cards use for the thing. If the rules say
  "Combat", nothing in the code says "Fight". An invented synonym
  must be translated back on every reading: it confuses human
  readers and loads agent contexts with irrelevancy. Look the word
  up in the print before coining one; where the print has no word,
  describe the thing in the print's vocabulary (a result is
  "applied", losses are "inflicted on" a force, which "loses
  steps"), with the affected force as the subject. Put this in
  every subagent brief, with the glossary so far. When a serialized
  field is renamed to comply, old saved games keep loading through
  an alias, proven by a test. Silver Bayonet's `Owed` struct,
  "debt" and "pays" (2026-12-20) cost a rename across engine, page,
  tests and records.
- **A specification scenario or quiz card shows the situation as
  played.** Strengths, odds column, shifts, the die, each DRM in
  the card's printed wording, the modified roll, and the result
  exactly as the table prints it ("D2F1", never "a D result with
  an F"), produced by a real resolution in the engine with stated
  dice, not a hand-built state.
- **Bots read a public view only**, never full state, enforced by
  an import test — otherwise the bot cheats by accident and the
  solitaire game is worthless.
- **Art is single-sourced.** A build script copies the existing
  SVG/PDF toolchain's output; no hand-edited duplicates.
- **Constrain subagent command shapes in the brief.** Agents that
  shell out freely prompt-storm the operator. Name the
  allowlisted verbs; tell them to prefer file tools over `cat`,
  `grep`, `ls`; forbid `&&` chains.
