---
name: hex-review-tiles
description: Cut one review tile per hex from a hex map's sheet image, so reader agents or a person can read each hex's terrain and what crosses each of its sides against the print. A tile is two panels of the same crop at 2x, the print untouched beside a faded legend with the hex outline, the six sides lettered and the neighbours numbered, plus a metadata file that maps any tile pixel back to sheet pixels. Use before a terrain harvest by agents, a terrain checklist, or any page that puts a program's reading of the map beside the print for checking (engine calibration). Read map-digitization.md first for the lattice and graph this needs.
disable-model-invocation: false
---

# Hex review tiles

A terrain reading of a hex map is only as good as what the reader
looked at. A whole-sheet image is too small to read a side, and a
tight crop loses which neighbour is which. A review tile shows
one hex with half of each neighbour, at twice size, and labels the
sides and neighbours in the margins, so that nothing is drawn over
the ink being read. The same tile then serves every later step:

- the reader agents who harvest the terrain;
- the review page that settles their disagreements;
- the checklist a person ticks against the print;
- the page that sets a game engine's movement costs beside the hex
  they were computed from.

Reference implementation: `~/src/silver-bayonet/tools/terrain.rb`
(`tiles`, the `Tile` class). It was built for GMT's *Silver Bayonet*
Pleiku map from the VASSAL module's sheet image, 90 hexes. The same
repository shows the tiles' four uses:

- the readers' brief: `.development/plans/terrain-harvest-brief.md`;
- the merge and its review page;
- the Terrain view: `webgame/page/src/terrain/`;
- the Moves view: `webgame/page/src/moves/`.

## Inputs, and what they must already be

- **The sheet at its original pixels.** Crop from the source image,
  never from a rescaled copy. Enlarge 2× with Lanczos; never shrink.
- **A frozen hex graph.** For each playable hex, the graph gives its
  centre in sheet pixels and its neighbour in each direction (or none
  at the edge). For each side, it gives the side's two end points. Take
  the outline from those end points, not from an ideal hexagon: the
  print departs from regular (Silver Bayonet's hexes were 0.3 % short),
  and the legend has to sit on the printed lines. How the graph is
  made is in `~/.claude/playbooks/map-digitization.md` (lattice
  fit or VASSAL `HexGrid`).
- **The lattice**, to number a neighbour outside the playable area
  (see the edge rules below).

## The tile

```text
 ┌──────────────── left: the print ───────────────┐   ┌──── right: the legend ────┐
 │ 4408                    A 4407                 │   │ 4408 legend: outline ...  │
 │ F       ┌──────────────────────────┐       B    │   │   faded crop, the hex     │
 │ 4307    │  crop, untouched, 2x     │    4507    │   │   outline in magenta,     │
 │ E       │  (hex + neighbours'      │       C    │   │   A..F just outside each  │
 │ 4308    │   near halves)           │    4508    │   │   side, each neighbour's  │
 │         └──────────────────────────┘            │   │   number at its centre    │
 │                         D 4409                  │   │                           │
 └─────────────────────────────────────────────────┘   └───────────────────────────┘
```

- **Left panel: the print, untouched.** The hex number goes in the top
  margin. Each side's letter, with the number of the neighbour across
  it, goes in the white margin where a ray from the centre through
  that side's midpoint leaves the picture. Nothing is drawn on the ink.
- **Right panel: the legend.** The same crop faded (`-fill white
  -colorize 45%`). On it:
  - the hex outline in one ink colour (magenta reads on map colours);
  - the six letters just outside their sides;
  - each neighbour's number at its centre, and the hex's own number
    at its own centre.
- **Side letters** go clockwise from the topmost side. On flat-top
  hexes that is A N, B NE, C SE, D S, E SW, F NW. On pointy-top hexes
  the six directions differ, so write the mapping into the readers'
  brief and the metadata.
- **Size.** HALF, the crop's half-width in sheet pixels, must take in
  the hex and its neighbours as far as their centres, plus a band. For
  Silver Bayonet (circumradius 64, dx 96, dy 110.5) HALF is 130, at
  scale 2. White margins of 92 tile pixels at the sides and 50 above
  and below hold the labels; a 24-pixel gap separates the panels.

## Edge rules

- **A neighbour off the playable area** has no number in the graph.
  Reflect the centre through the side's midpoint to get the hex
  across, number it from the lattice, and print it in parentheses,
  for example "(4410)". Above the sheet it is "(off map)".
- **A hex whose crop leaves the sheet** (a top row such as row 00)
  is padded with white on the missing side, so the crop keeps its
  origin: crop, then `-background white -gravity South -extent`
  back to the full size. The metadata then stays true.

## The metadata (`tiles.json`)

One record per tile:

- the hex and the tile's file name;
- the centre;
- `sheet_origin` and `sheet_size` of the crop;
- `scale`;
- `panel_origin`, the white margin;
- for each letter, its direction, side id and neighbour.

A reader's or a click's tile pixel maps back to sheet pixels as
`sheet = sheet_origin + (panel − panel_origin) / scale`. Agents never
do that arithmetic; the merge tool does. Write the file only when
every playable hex is built, so a partial run never overwrites it.

## ImageMagick, in one call per tile

- Crop, pad, enlarge once into `mpr:raw` (`-write mpr:raw +delete`),
  then build both panels from it in parentheses and `+append` them
  with a white gap. One process per tile; 90 tiles take seconds.
- Pass a font *file* (`-font '/System/Library/Fonts/Supplemental/Arial
  Bold.ttf'`); fontconfig names fail on some macOS ImageMagick builds.
- Centring labels needs a width. A digit and capital advance of about
  0.6 × the point size for Arial Bold is close enough, with no
  font-metrics call.

## Where the tiles live

- **Tiles are generated, never committed.** They come from the sheet,
  the graph and the tool, all committed, by one command (`ruby
  tools/terrain.rb tiles <region> [HEX ...]`). A list of hexes
  rebuilds only those.
- **`/tmp` is cleared without warning.** On macOS the Silver Bayonet
  tiles vanished from `/tmp/silver-bayonet/webgame/terrain-tiles/`
  between two sessions. A consumer that copied them (the web page's
  `public/assets/`) kept its copy. Give every consumer the rebuild
  command in its own words: the asset script warns, and the page shows
  "No tile for 4408: run …".
- A brief that sends readers to `/tmp` says to run the tile command
  first, and the lead runs it before dispatching.

## Check the tiles before anyone reads them

Read three tiles at full size before dispatching or publishing:

- an interior hex;
- an edge hex (a top-row or last-column hex, to see the padding and a
  parenthesised neighbour);
- a hex with a road across a side.

On each, check four things:

- the outline lies on the printed hex;
- each letter sits outside the side it names;
- each neighbour's number matches the print's;
- no label touches the ink in the left panel.

Then check the tile count against the graph's playable hexes.

## Using them

- **Reader agents.** Give each reader an explicit hex list, never an
  index into a shared batch file. Readers use only Read and Write, and
  read the sheet's own terrain key and worked examples first. Each
  answers in a closed vocabulary, with sides by letter and an
  `unclear` escape. Run two passes, the second blind and in the
  opposite order, and check coverage per answer file before merging.
  Agreement becomes the frozen terrain file. Each disagreement becomes
  a review card with the tile beside the two answers (the
  `operator-review-page` skill). The reasons, with measured
  accuracies, are in `map-digitization.md` ("Terrain classification
  by Haiku-class agents").
- **People checking the data.** Use one card per hex: the tile beside
  what the data records, a "matches" tick and a "wrong; it is …"
  field. Undecided hexes go first.
- **People checking a program's reading.** Put the costs the program
  computes from its terrain beside the tile, side by side. These are
  the cost to enter each hex, and the cost across each side both ways.
  Use the program's own cost function, not a second copy of the
  terrain, and save the marks where the agent can read them. On Silver
  Bayonet, the person's doubt about three of the engine's findings
  traced to the engine charging the terrain's cost where the map's road
  crossed the side. That view was built so the next error of that
  kind shows up beside the print instead of in a finding.

## Model classes

Making the tiles is a tool's job and needs no model judgment. Porting
`terrain.rb`'s `Tile` geometry to a new map's graph is ordinary
engineering. Reading the tiles follows the model-class guidance in
`map-digitization.md`. Checking the tiles at full size, as described
above, is the lead's job, at the lead's own model class.
