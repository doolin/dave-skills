# A scenario of our own in a VASSAL module

Add a designed scenario to a game's VASSAL module for local play and
logged games: a predefined setup in the Scenarios menu, optionally on a
board made from the scenario card. Reference implementation:
`~/src/silver-bayonet/tools/vassal_scenario.rb` and
`tools/vassal_card_board.rb`, driven by
`scenarios/pleiku/vassal/scenario-p.yml`; notes in
`reference/vassal/README.md`.

## Non-negotiables

- **Write a copy, never the module.** The output is a new `.vmod`
  beside the original (`<module>-local.vmod`).
- **Never change the printable card to feed the module.** Not even
  invisible marks that leave it pixel-identical (a standing rule).
  Read positions from the finished PDF.
- **Prove the encoder before writing a save:** re-encode every piece in
  every save of the module, byte for byte.

## Facts that shape it

1. A `.vmod` is a zip: `buildFile` (XML), `moduledata`, `images/`, and
   the predefined `.vsav` files. A predefined setup is one
   `<VASSAL.build.module.PredefinedSetup file= name= useFile="true"/>`
   line plus its `.vsav`.
2. A `.vsav` is a zip of `savedGame`, `savedata`, `moduledata`.
   Older saves obfuscate `savedGame` as "`!VCSK`" + a key byte in hex +
   hex pairs, each XORed with the key; VASSAL 3.8 writes it
   xz-compressed instead. Check the first bytes and read both.
3. Decoded, it is commands split on ESC: `begin_save`, an empty one, a
   nested block of `+/id/type/state` AddPiece commands (each but the
   last ending in a backslash, the escaped ESC), then the windows'
   `…BoardPicker\t<board>\t0\t0` lines, notes, `end_save`.
4. SequenceEncoder: tokens joined by a delimiter; a backslash goes
   before each delimiter inside a token and nothing else, so nesting
   adds a backslash per level. A piece's type and state are trait
   chains on `\t`, outermost first, `BasicPiece` (`piece;;;image;name`,
   state `map;x;y;gpid`) last. Pieces come before the stacks that list
   them (`stack` type, state `map;x;y;id;id…`).
5. Palette PieceSlots hold `prototype;NAME` traits; VASSAL expands them
   (the prototype's traits and states, minus its BasicPiece) when a
   piece is placed. Expand, then compare with the module's own saves;
   older saves can predate a palette edit, so a match with any save
   passes.
6. A module's scenario boards (extra `Board`s in the main map's
   `BoardPicker`, chosen by the save's BoardPicker line) are often the
   scenario card rendered at the map's scale. Units that set up go in
   hexes; others sit on their printed counters; the turn marker on the
   card's track. Washing out the printed counters in the board image
   makes an emptied slot read as empty.
7. Grid attributes: `x0`/`y0` must be integers (VASSAL 3.8 refuses to
   load otherwise); `dx`/`dy` may be decimal. A board-level `HexGrid`
   with `HexGridNumbering` (`hOff`, `vOff`, `stagger`) chosen with the
   same column parity as the main map reports the same hex numbers.
8. Positions in a finished PDF: `pdftocairo -svg` gives `<use>`
   transforms for image placements (JPEG sources keep their bytes, so
   match artwork by bytes) and vector paths with their transforms (a
   map's hex outlines place the map). TeX's `\pdfsavepos` inside TikZ
   or tcolorbox misses PGF's transform; do not use it.

## Procedure

1. Unpack the module and decode its saves (reference: `tools/vassal.rb
   extract`, `saves`, `dump`, `slots`).
2. List the scenario's pieces by palette entry name and where each
   starts, in a data file.
3. Build each piece from its PieceSlot with prototypes expanded; run
   the round-trip and expansion checks.
4. Take a template save of the same module for the header, displays,
   decks and markers; keep only what the scenario needs.
5. If the scenario has a card: render it at the map's px/in, read
   positions from its PDF, check the map placement against every hex,
   write the `Board` with grid and zones, and draw the computed
   positions over the image to look before shipping.
6. Write the save, the board image and the `buildFile` lines into a
   copy of the module. Open it in VASSAL; on "error loading", read
   `~/Library/Application Support/VASSAL/errorLog-<version>`.

## Model classes

The encoder, expansion and geometry are deterministic code, so no
reader agents. Visual checks of the overlay image need a
vision-capable model; play is verified by hand in VASSAL.

## Logged play

How VASSAL 3.8 logs (menu text as 3.8 shows it):

- **File → Begin Logfile…** starts a recording in memory; **End
  Logfile** writes it whole. A crash loses it; it cannot be appended
  to once written; a new logfile under an existing name overwrites it.
- A `.vlog` is the whole game state at Begin Logfile followed by one
  `LOG\t<command>` per step, and replays only its own stretch. A
  `.vsav` is positions only. No file refers to another and there is no
  game identifier: a game is a chain of logs, each opening where the
  last ended, and that chain is ours to keep (a manifest) and check.
- A drop logs one `M/` move per piece, then the map's report chat
  line, which carries VASSAL's own location names: check computed
  hexes against it. Player chat arrives as `<player> - text`.
- Undo undoes the last command of any kind, chat included. Its chat
  line `* UNDO: <report>` carries what was undone: a player's line
  undoes that note, a `moves` report a move. Match by kind.
- A flip is a ChangePiece (`D/id/state`) that changes a Layer
  (`emb2`) level: positive is active, showing the level's image from
  the type's 17th field; otherwise the BasicPiece image shows. `D/`
  also carries the moved flag, so only a change of face is a flip.
  Markers flip the same way. Check faces, not only places, against
  the final save.
- A stack's AddPiece lists its members bottom first, and a marker
  placed from a unit's menu (`M/` from map `null`, `under` = the piece
  beneath) sits directly above it. Markers share names, so track
  pieces by id.
- A Turn Counter (TurnTracker) writes its report only when its state
  changes, and a new game resets it onto its first phase, so that
  phase never reaches the log. Start it one step back in the
  predefined save: a top-level `TURN<id>\t<state>` line after the
  board pickers (ids `TurnTracker0`, `1`, … in buildFile order). Copy
  the state's form from a save VASSAL wrote (`0|5;0;false;-1;0\;0\;0\;
  true,…`: level, then the counter's value, sub-level, loop and loop
  limit holding the list's index, sub-level, first index and active
  flags). Reference: `turn_states` in silver-bayonet's
  `tools/vassal_scenario.rb`.

### Pieces and their verbs

VASSAL logs every drag as "X moves A -> B", whatever X is. A
write-up must not inherit that verb: players do not say a Fatigue
marker was moved from the tray to a hex. Each kind of piece has its
own verb, and the decoder records the kind, not VASSAL's word.

| Kind | Examples | Where it lives | Verbs |
|---|---|---|---|
| Unit | companies, batteries, HQs | hexes, off-map boxes | moves, enters, is eliminated or removed |
| Unit marker | Fatigue, First/Final Fire, Assault/Maneuver, supply status | on a unit | placed on, removed from; carried when its stack moves |
| Hex marker | an artillery unit's Target | on a hex | placed in, removed from |
| Game-state marker | Game Turn, phase | its track | moves along the track (advanced; a step back is a correction) |
| Faction marker | victory points, Air Points | its track | moves along the track (adjusted up or down) |

How to tell them apart in a log:

- **Unit or not** comes from the game's own roster of printed counters,
  never from the name's shape. Everything else is a marker.
- **A drop with a unit in it** is a move of its units. The markers in
  the stack are carried; record them apart from the units, so a
  "Units" column or a unit index never lists a marker.
- **A drop of markers alone** is read by where it lands. On a hex it is
  a placement again: a marker put on its next target, or a misplaced
  marker put right. Keep where it was, so a correction reads as one
  ("placed in 4702 (was in 4603)"). From a track to a track it is a
  move along the track.
- **"On" is not always a unit.** A drop's `under` can be empty (a
  marker dropped on a stack) or another marker (one marker on top of
  another). A hex marker names its hex, not a unit; a unit marker on
  a marker belongs to the unit under that marker stack. Do not guess a
  unit VASSAL did not log; resolve it from the stack, the players'
  notes or the rules, and list what cannot be resolved as an ambiguity,
  with its alternatives.
- **The vocabulary is per game.** A new game's marker set, tracks and
  roster are read from its own rules and counter sheet before its
  first log is decoded.

The routine for the player: Begin Logfile at the start of each player
turn; notes typed in chat; a phase with nothing to do marked by typing
only `na`, `n/a` or `not applicable` (any case), which the decoder
records as such and the write-ups show as one line, not a section with
a map; dice from the module's dice buttons only; at
the turn's end End Logfile and Save Game under names a tool has
checked are free, and commit both at once (reference:
`tools/checkpoint.rb names|commit`, which refuses a used name and any
committed log changed on disk, i.e. saved over). Do not ask the player
for phase lines: phases are worked out from the record (turn marker,
entries, moves, combat markers, notes) and set in a hand-kept manifest;
a step out of order is recorded as a retcon, a slip in chat as a
correction, and the log is never edited. Keep the files in one
directory per played game, `deep_dives/<scenario>/game-<n>/`
(`play.yml`, `logs/`, `record/`, `report/`); decode each into a
record, replay it onto the matching save, and typeset from the
records. In the typeset figures, draw counters with an outline and a
shadow so a stack's edges show, step each up the stack down and right
so every designation stays visible, and draw a stack moved hex by hex
as one route, not a copy per hex.

The same records can make an EPUB 3 book (reference:
`tools/scenario_p_epub.rb`, built to the dreader authoring guide in
gist doolin/fef7cb49e5f179e1fe6206ed6e93dfa3): a chapter per player
turn, every step with a stable id, corrections and retcons as
endnotes, a linked glossary, an index of units with a locator per
step. Reuse the PDF report's state and geometry so the two cannot
disagree. Render map figures to raster at build time: inline SVG
pulling in separate image files showed nothing in dreader though it
validated. Check with EPUBCheck (`java -jar` from the W3C release
zip) and by opening the book in the reader. Board images cut from a publisher's map make the module copy
unshareable; publish the logs, the record, the write-up and the
builder. Reference: `~/src/silver-bayonet/tools/vassal_log.rb`
(`drop`, the piece kinds), `tools/scenario_p_report.rb`,
`deep_dives/scenario-p/`.
