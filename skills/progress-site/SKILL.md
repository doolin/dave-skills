---
name: progress-site
description: Put a game digitization's work in progress on one local page that the operator keeps open while agents work. The page shows each component (map, counters, rules, charts, cards, forms) with its items and their status, the changelog and recent commits, and every SVG the project emits, in a viewer that draws the SVG itself layer by layer over the print. It is served by a small standard-library Ruby server that is copied into the project as `bin/dev`; the page updates itself as files change. Use it when starting a digitization's progress page, when adding a component or an SVG to one, and whenever work moves (update the progress file, then give the operator a link to the view that shows the change).
---

# Progress site

A digitization runs for weeks, with agents working on the map,
counters, rules and charts while the operator decides what the
print means. The operator needs one page that shows where every
part stands and what the work looks like now. That means the
drawing itself, not a description of it. This skill is that page.

This folder holds the reference copy:

| Path | What it is |
| ---- | ---------- |
| `dev` | the server, to copy to a project's `bin/dev` |
| `site/` | the page and the vendored KaTeX, to copy to a project's `site/` |
| `test/progress-site.bats` | the reference copy run in a fixture repository |

Reference implementation: ttmi-first-indochina-war (`bin/dev`,
`site/`, `.development/site.json`, `.development/progress.json`,
and the server's rspec specs `spec/dev_spec.rb` and
`spec/dev/http_spec.rb`). The plan, with a survey of what
spi-freedom-in-the-galaxy and silver-bayonet had before, is in
`.development/plans/progress-site.md` there.

A change made in a project's copy that every project should have
comes back here by hand, and the test here is run again
(`scripts/check`).

## The contract

- **Local only.** The server listens on 127.0.0.1. The page makes
  no request off the machine and loads no font, CDN or asset from
  anywhere else. KaTeX is vendored under `site/vendor/katex/`.
- **Everything opens inside the site.** Nothing opens a new tab.
  Documents are drawn from their markdown in the site. Other pages
  (a review page, another local server) open in a frame under the
  site's header, so the nav stays in place.
- **The server is copied, never run from the skill.** `dev` is
  copied to the project's `bin/dev`, and `site/` to the project's
  `site/`. The copies then belong to the project, which may change
  them. The skill's copy is the reference that new projects start
  from.
- **The server writes nothing.** It reads the two JSON files, the
  changelog, git and the files they name. Answers, picks and
  decisions stay with the tools that already record them (review
  pages, click servers). `bin/dev --shot` writes only the picture it
  is asked for.
- **There is no build step.** The page is drawn in the browser from
  `/api/*`, which reads the files on every request. The page polls
  `/api/state` once a second, gets a version (mtime and size) for
  every file it shows, and redraws only what changed. An agent that
  edits the progress file or re-emits an SVG has updated the page.
- **`/files/` serves only the roots `site.json` lists.** Paths that
  leave a root by `..` or by a link are refused. `original/` (the
  camera originals) is never served, even if it is listed.
- **Standard library and plain JavaScript.** Ruby 4 ships no web
  server, so `bin/dev` carries a small HTTP server of its own. It
  needs no gem, npm package, framework or build.
- **Statuses are a closed set:** `done`, `running` (an agent is on
  it), `next`, `review` (waiting on the operator), `blocked`,
  `planned`. `bin/dev --check` refuses any other status and names
  the item.

## The files

| File | Owner | Changes |
| ---- | ----- | ------- |
| `bin/dev` | copied from the skill | rarely |
| `site/index.html`, `site/site.js`, `site/doc.js`, `site/site.css`, `site/vendor/katex/` | copied from the skill | rarely |
| `.development/site.json` | the project, written once | when an SVG, a root or a link is added |
| `.development/progress.json` | agents | every time work moves |
| `.development/changelog.md` | agents | when work ships |

`site.json`:

```json
{
  "title": "The First Indochina War 1950-52",
  "port": 4750,
  "progress": ".development/progress.json",
  "changelog": ".development/changelog.md",
  "roots": ["renders", ".development", "docs"],
  "svgs": [
    { "name": "Map", "path": "renders/svg/map.svg",
      "print": { "path": "renders/serve/stitch.jpg", "x": -273.0, "y": -317.94, "width": 6376, "height": 4324 } }
  ],
  "docs": [ { "name": "Algorithms", "path": "docs/algorithms.md" } ],
  "links": [ { "name": "Click page", "url": "http://127.0.0.1:4749", "start": "`bundle exec exe/fiw serve`" },
             { "name": "Review stack", "path": "map/aids/review.html" } ]
}
```

A link is a file under a root (`path`) or another local server's
page (`url`). The site starts no server. It checks every few
seconds whether each `url` answers, and marks the link "(not
running)" when nothing does. Opening a link marked that way shows
its `start` command, and opens the page as soon as it answers, so
give every `url` link a `start`.

Every key has a default except `svgs`. `print` places a raster of
the print under the SVG in the SVG's user units. `x` and `y` give
the raster's top-left corner, and `width` and `height` its size.
Derive these from the registration the project already has; never
fit them by eye. The print must be a derived raster in a served
root, never a file in `original/`.

`progress.json`:

```json
{
  "title": "...",
  "components": [
    { "id": "map", "name": "Map", "note": "One line on what this component is.",
      "items": [
        { "name": "Roads", "status": "done", "note": "71 road lines.", "evidence": "renders/svg/map.svg" } ] },
    { "id": "counters", "name": "Counters", "note": "...", "items": [] }
  ],
  "later": ["VASSAL module"]
}
```

List every component of the game from the first day, even those not
yet started. A component with no items shows as "Not started", so
the page shows the whole extent of the game. `evidence` is the file
that shows the item: one of the SVGs in `site.json` opens in the
viewer, and any other file opens as itself. Notes may use
`backticks` for code.

The changelog is the project's `.development/changelog.md` as it
already is. The page reads each top-level bullet (with its
continuation lines) as one entry, takes a leading `YYYY-MM-DD —`
as the entry's date, and keeps the level-2 heading an entry sits
under.

## Documents

The markdown file is the canonical text. The site draws it as HTML,
and LaTeX or any other output can be made from the same file.
`site/doc.js` reads the markdown that a register or a rules
transcription needs:

- headings (`##` and `###` make the contents column), paragraphs,
  nested lists, tables, quotes, code fences, links (a relative link
  to another listed document or a heading opens in the site);
- **math in TeX**: `$…$` inline, and a `$$ … $$` block or a
  ` ```math ` fence for display. GitHub reads the same notation, so
  the file stays readable there, and LaTeX takes it unchanged;
- **pseudocode** in a ` ```algorithm ` fence. The first line is the
  caption. `Input:`, `Output:`, `Require:` and `Ensure:` lines come
  next. Each further line is a numbered step, indented two spaces
  per level, and `//` starts a comment. Keywords are set bold,
  one-letter variables italic, and CamelCase procedure names in
  small caps. `$…$` math works inside it.

```algorithm
Refit without outliers
Input: points $P$; hex width $W$
K ← P
repeat 3 times
  H ← FitHomography(K)            // normalized DLT
  K ← $\{p \in P : r_p \le 0.25\,W\}$
return H, K
```

Write math as TeX, not Unicode (`$A^\top W A$`, not `AᵀWA`). Use
pseudocode for a procedure whose control flow matters: loops,
rounds, early exits. A numbered list is enough for a sequence of
steps.

KaTeX is vendored, never fetched: the version and its integrity are
in `site/vendor/katex/README.md`. To update it, run `npm pack
katex@VERSION` into a scratch folder, check the integrity, and copy
`dist/katex.min.js`, `dist/katex.min.css`, `dist/fonts/*.woff2` and
`LICENSE`.

## Setting it up in a project

1. Copy the server and the page:

   ```bash
   cp ~/.claude/skills/progress-site/dev bin/dev
   cp -R ~/.claude/skills/progress-site/site site
   ```

   `bin/dev` finds the repo root as the folder above `bin/`.
2. Write `.development/site.json`, using a port from the registry
   below, and reshape the progress file by component. If the project
   already has a progress page, retire it, so there is one place to
   look.
3. Run `bin/dev --check`. It prints each fault and exits 1 if there
   are any. It also prints a note for each named file that is not
   built yet, which is not a fault, because renders are usually
   ignored by git.
4. Add specs for `bin/dev` at the project's coverage floor, as
   ttmi's `spec/dev_spec.rb` and `spec/dev/http_spec.rb` do. The
   routes are tested as calls, without sockets.
5. Start `bin/dev`, open the page, and take a screenshot of the
   overview and of one SVG in the viewer, with the print in swipe
   mode, with `bin/dev --shot` (below). Put the screenshots in
   `renders/site/` and give their full paths.

If `bin/dev` already runs something else (for example a Vite dev
server for a web game), ask the operator whether `bin/dev` should
start both or whether the site should start from `bin/site`.

## Keeping it current (every agent, every step)

- When an item moves, change its `status` and `note` in the progress
  file in the same step, then run `bin/dev --check`.
- When work ships, add a changelog line.
- When reporting a change to an SVG, give the operator a link to
  the view that shows it, beside or instead of a PNG crop. Every
  viewer state has its own address: open the SVG, frame the place,
  choose the layers and the print mode, then copy the address bar
  (the **Copy link** button does this), for example
  `http://127.0.0.1:4750/#/view/0?vb=3300,1700,1500,1000&print=swipe&x=0.5`.
  An agent can write such a link directly, because the hash
  parameters are documented in `site/site.js`: `vb` (a box in user
  units, fitted to the window), `off` (hidden layer ids), `print`
  (`off`, `overlay` or `swipe`), `o` (the SVG's opacity in overlay)
  and `x` (the divider's position in swipe, 0 to 1).
- When a picture of a view is wanted, take it with `bin/dev --shot`,
  one command, never a hand-built Chrome command line:

  ```bash
  bin/dev --shot '#/view/0?print=off' renders/site/map-svg.png
  bin/dev --shot '#/view/0?vb=3300,1700,1500,1000&print=swipe&x=0.5' renders/site/swipe.png --size 1200x900
  ```

  VIEW is a hash of the site (as above) or a full local URL. The
  site must be running: `--shot` reads the port from `site.json`,
  and when nothing answers it says so and exits 1; it never starts a
  server. It finds Chrome (`CHROME_PATH`, else Chrome or Chromium on
  `PATH`, else the macOS application), makes OUT's folder, runs
  `--headless=new --disable-gpu --hide-scrollbars
  --window-size=1600,1100 --virtual-time-budget=10000
  --screenshot=OUT` (`--size WxH` sets the window), drops Chrome's
  log lines from what it prints, and prints OUT's full path. Exit 0
  with a picture, 1 when there is none, 2 for bad arguments. A
  hand-built command, chained after `mkdir -p … &&`, matches no
  allowlist entry and prompts every time.

## Making SVG worth looking at here

The viewer shows what the SVG carries, so the SVG should carry it:

- **Inkscape layers.** Use `<g inkscape:groupmode="layer"
  inkscape:label="Roads" id="layer-roads">` for each layer, nested
  for sublayers. The layer panel is built from these. A layer
  without an id gets one from its label.
- **Ids and data on what the operator will point at.** Hovering
  shows the nearest element with an id, with its class and
  `data-*` attributes, for example `#hex_12_7`, `class="hex
  flatlands"`, `data-terrain`. Give an id and data to every element
  that someone may want to identify.
- **One coordinate system with the print.** When the SVG's user
  units are the print raster's pixels (or a fixed scale of them),
  the `print` placement is a single offset, and the swipe mode
  shows registration errors directly.

## Ports

One port per repository, so several sites can run at once:

| Port | Repository | Server |
| ---- | ---------- | ------ |
| 4747, 4748 | siblings' click servers | (existing) |
| 4749 | ttmi-first-indochina-war | `fiw serve`, the click page |
| 4750 | ttmi-first-indochina-war | `bin/dev`, this site |
| 4751 | first-team-vietnam | `bin/dev`, this site |
| 4752 | first-team-vietnam | `rake webgame:dev`, the web game (Vite) |

Add a row when you assign a port.

## Later, not now

- **A game engine.** Where a project has an engine (silver-bayonet's
  web game), the viewer is a plain module that the engine's page can
  load, and the routes are a table that an engine server can mount.
  The engine can then draw its own reading of the map (each hex's
  terrain, what crosses each hexside) as one more layer over the
  SVG.
- **Serving it publicly.** This means a static export of the same
  pages, with the stamp and the `original/` refusal kept. This skill
  does not cover it yet.
- **Comparison over time.** That means the SVG against its version
  at a given commit. (A headless capture of one view is
  `bin/dev --shot`.)
