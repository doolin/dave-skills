# Rules as text

A printed game's rulebook, player aid cards, errata and scenario
cards (PDFs) → a verified, section-addressed text of the rules in
the repository, plus a rules reader agent that answers from it.
For any project that must decide what a game's rules say: a web
implementation, a companion, a scenario design, a review.

Status: run once, on GMT's *Silver Bayonet* (40-page rulebook, 6
player aid cards, errata, 6 scenario card PDFs; 2026-12-21).
Stages 1–5 proven there. Update when a second game has run.

Reference implementation: `~/src/silver-bayonet` —
`tools/rules_text.rb` (the extractor and its check),
`reference/rules-text/` (the text, `INDEX.md`, `README.md`,
`VERIFICATION.md`, `corrections.yml`, `line-end-hyphens.md`),
`.claude/agents/rules-as-printed.md` (the reader),
`.development/active/SB-0061-*.md` (the ticket).

Companion: `wargame-web-implementation.md`, section "The
print-only rules reader", for why the reader exists and how to
ask it.

## What you get, and what you do not

- **Quotations that can be trusted and checked in a minute.**
  Every rule under its printed number with its page; search
  across the whole rules; a file a person or another tool can
  read.
- **A record of the print's own slips**, found for free: wrong
  cross-references, Index entries naming the wrong page, a
  heading hidden under a box.
- **Not a cheaper rules reader, as measured.** On Silver Bayonet
  the same six-part question cost 105,000 agent tokens read from
  page images and 101,000 from the text (the text run had no
  search tool). Do not sell this as a token saving until a run
  with search shows one. Its worth is accuracy and reuse.

Cost on Silver Bayonet: about 280,000 agent tokens to build,
480,000 to verify. Say so before starting.

## Facts that shape it

1. **Look for a text layer before anything else.** A modern
   publisher's PDF is born digital: the text is in the file. All
   13 Silver Bayonet PDFs were. Extract; never retype, never OCR
   what can be extracted. A PDF that is a scan is listed for the
   owner's decision, not OCR'd on the quiet.
2. **Plain extraction scrambles two-column pages.** Take every
   run of text with its position (`pdftohtml -xml` gives
   position, font and color), split the page at the gutter, cut
   it into bands wherever a run crosses the gutter (a heading, a
   wide box), and read each band's columns top to bottom, left
   then right. Prove the order on two pages by reading the page
   image.
3. **Color and font survive in the XML route.** The "changes in
   blue" of a living rulebook and the red of an errata sheet can
   be marked (`{blue}…{/blue}`). Bold and italic were left out.
   If color cannot be had cheaply, mark nothing and say so.
4. **A second extractor is the dropped-text alarm.** Count the
   words per page with `pdftotext` and compare with what was
   written. Tolerance on Silver Bayonet: 3 words a page.
5. **The alarm is blind where it shares the maker's crop.** A
   card region's box stopped above a DRM line, and the word
   count was cropped to the same box: the line was missing and
   the check was clean. Only the page-image verifier found it.
   Count against the whole page, not the region.
6. **Turned and upside-down text is dropped.** Scenario cards
   printed partly rotated lost that text in the XML route. Fall
   back to the other extractor for those pages, mark their order
   as unreliable, and send the verifier there first.
7. **The text layer holds things the page does not show**, and
   the reverse: a heading lying under a box, a lowercase "l" for
   "I" that looks the same in print. Record these; do not
   "correct" the print.
8. **A printed Index gives topics and pages, not rule numbers.**
   Take the list of rules from the contents page for the "every
   rule is present" test, and test each Index entry against the
   page it names. Expect the Index to be wrong in places.
9. **Table cells are a different job.** Keep them in their own
   verified transcription (see `wargame-web-implementation.md`,
   stage 3); the text holds the notes, DRM lists and
   explanations around the tables and says where the cells are.
10. **The maker cannot verify its own text.** A second agent,
    which did not make it and is told not to trust it, reads
    every page image against the text. It found 4 differences
    that changed meaning, 5 of wording, 23 of layout, after the
    maker's check was clean.

## Stages

1. **Inventory** (any model). List every PDF of the game: the
   rulebook, each player aid card, errata, scenario cards,
   designer's notes. For each: pages, text layer or scan. Decide
   with the owner what is in scope. Note where the files live;
   they usually stay outside the repository.

2. **The extractor and the text** (Opus). One Ruby tool,
   `tools/rules_text.rb`, with `build` and `check`. It calls
   poppler's programs itself (`pdftohtml -xml`, `pdftotext`,
   `pdfinfo`), so the only command anyone runs is the tool.
   Output under `reference/rules-text/`:
   - `rulebook/`, one file per top-level section; each rule a
     block headed by its number exactly as printed, with its
     page; play notes, design notes, quotations, examples and
     the example of play kept and marked as what they are;
     pictures as `[image: …]`; the Index as its own file.
   - `cards/`, the rules text of the cards, the errata, each
     scenario card's special rules and victory conditions.
   - `INDEX.md`: every rule number with title, page and file.
   - `README.md`: what this is, that the PDF is the authority,
     how it was made, what is left out, the date.
   - `line-end-hyphens.md`: every line-end hyphen rejoined or
     kept, so the choice can be reviewed.
   The print's spelling, punctuation and typos are copied, never
   mended.

3. **The check** (part of the tool). It fails with a list when:
   a rule of the contents has no block; rule numbers within a
   section are out of order or doubled; a bracketed
   cross-reference points to no block; a page yields no text;
   the words written differ from the second extractor's count
   beyond the tolerance. Each failure is either fixed or entered
   in the tool as *explained*, with the reason and "seen on the
   page image <date>". A clean run prints one summary line.

4. **Verification** (Opus, a different agent, blind to the
   maker's reasoning). It reads the README and INDEX, then every
   page image against the text, three or four pages a call. Per
   rule: first and last sentences word for word, every number,
   every cross-reference, every can / cannot / must / only /
   never, every DRM and list in full; in full, every section a
   ruling is likely to rest on. It writes `VERIFICATION.md`:
   every difference (file, rule, page, text has, page has,
   severity), the print's own oddities confirmed, what it did
   not verify, a verdict per document. It fixes causes in the
   tool; one-offs go in `corrections.yml`, each entry with the
   exact extracted text, the corrected text, the page and the
   date, and the build stops if an entry no longer matches
   exactly once. It never edits a generated file by hand.

5. **The reader** (definition file, then a measured question).
   `.claude/agents/rules-as-printed.md`: tools Read, Glob, Grep
   and nothing else; it starts from `INDEX.md`, quotes from the
   text with section and page, follows cross-references, and
   confirms on the page image whatever its answer rests on when
   that turns on a minus sign, a list or box layout, a table
   cell, a setup panel, or anything `VERIFICATION.md` lists as
   unverified. It may not read the engine, data transcriptions,
   rulings, tickets or notes. Then ask one real question of a
   fresh reader and record what it cost and what it opened.

6. **Use the by-products.** The check's *explained* list and the
   verifier's oddities are the print's slips: write them up for
   the designer or the errata thread.

## Non-negotiables

- **The PDF is the authority.** Where text and page differ, the
  page is quoted and the difference recorded.
- **Verbatim.** Nothing corrected, modernized or tidied.
- **Generated, never hand-edited.** Every fix lives in the tool
  or the corrections file, so a rebuild keeps it.
- **Maker and verifier are different agents**, and the verifier
  is told not to trust the text.
- **The reader stays blind**: the text changes what it reads,
  never how it is asked (bare question, no hypothesis).
- **Say what was not verified.** Character-level dashes and
  minus signs at screen resolution, span boundaries of colored
  text, unnumbered front and back matter: list them, and have
  the reader confirm those on the page.
- **Copyright is the owner's call.** The rules' text in a
  repository is for the reader's use there; record it where the
  project records copyright follow-ups and go on.
- **One tool, one command shape.** Agents run only
  `ruby tools/rules_text.rb …`; the tool calls the PDF programs.
  An agent that runs `pdftotext` itself prompts the owner every
  time.

## A brief to hand another agent

> Read `~/.claude/playbooks/rules-as-text.md` and its reference
> implementation in `~/src/silver-bayonet` (`tools/rules_text.rb`,
> `reference/rules-text/README.md` and `VERIFICATION.md`). Build
> the same for this game, stages 1 to 3: inventory the PDFs at
> <path>, tell me which have a text layer, then write the
> extractor, the text and the check, and stop. Do not verify
> your own text; a second agent will. Copy the Silver Bayonet
> tool's approach, not its page geometry: measure this game's
> columns, boxes and rule-number pattern yourself, and prove
> reading order on two pages by reading their images. Report the
> counts, what the check says, and where a verifier should look
> first. Estimate the tokens before you start.

Then, separately, to a different agent: stage 4, with the
verifier's brief from this playbook; and stage 5.
