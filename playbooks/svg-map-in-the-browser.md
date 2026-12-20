# A large SVG map in the browser: fast, live, measured

A game or history map built as SVG (tens of thousands of elements,
curved lettering, a dense starfield or terrain texture) shown in a
browser page that pans and zooms smoothly, drawn live as a vector at
every scale, with no pre-rendered pictures. Learned on *Freedom in
the Galaxy*'s 4,986 by 3,216 map, 2026-12-19: from 1.5 seconds a
draw and a jerky zoom to a steady 60 frames a second.

Reference implementation: `~/src/spi-freedom-in-the-galaxy`.

- The design note with every measurement: `.development/plans/map-render.md`
- The bench scripts: `.development/plans/map-render-bench/`
- The tickets FITG-0059 (outlines), FITG-0061 (live viewBox
  viewer), FITG-0062 (WebGL starfield), FITG-0063 (GPU renderer
  spike), FITG-0067 (flicker)
- The code: `lib/freedom_in_the_galaxy/svg/outline.rb`,
  `commands/svg_outline.rb`, `site/viewer.rb`, `site/viewer.js`,
  `site/built_map.rb`

Read this BEFORE putting any large SVG map in a page, and BEFORE
reaching for tiles, a picture of the map, or a viewer library.

## The facts that shape it

1. **Measure each part alone, in the browser it ships to.** The
   obvious suspect is usually wrong. On FITG the 68,775 star circles
   looked guilty; timed layer by layer, the lettering was 90% of a
   Chrome draw and the stars under a tenth. `rsvg-convert` timings
   misled too: half of each was the cost of writing a large PNG.
   Time against an empty-layer floor.
2. **One `<text>` per glyph is the expensive thing.** Lettering set
   on arcs letter by letter (each glyph its own `<text>` with its own
   `rotate`) cost Chrome 0.3 to 1.4 s a draw for 4,359 glyphs; the
   same glyphs as outlines (`<path>`) cost about 50 ms for the whole
   map. WebKit and Firefox gain less (2 to 7 times) but gain.
   Outlines also make the map look the same in every browser: an SVG
   shown through `<img>` cannot load a web font, so live text falls
   back to whatever face each machine has.
3. **Keep the emitters writing text; outline in a build step.** Text
   is what specs, proofs, overlays and Inkscape editing read. Convert
   only the file that ships, with a parameterized command. Inkscape
   1.4 `--export-text-to-path --export-plain-svg` is deterministic
   (same bytes on two runs), keeps every id, keeps each glyph's
   letter in `aria-label`, and passes a strict SVG lint. It took
   4.6 s for the FITG map.
4. **The outline step must run where the layout's font is.** If the
   lettering was fitted to arcs with advance widths measured from a
   font file, Inkscape must find that same font, or it substitutes
   another silently and the arcs are spaced wrong. Refuse to run
   when the font file is missing. A CI machine usually lacks it
   (Helvetica on Linux CI), so the step belongs to the local site
   build, never to the gate.
5. **An `<img>` of an SVG cannot zoom smoothly.** The browser draws
   it once at a size and keeps the picture. A viewer that stretches
   that picture during a gesture (CSS transform) and resizes the
   image when the gesture rests gets: soft while moving, blank where
   zooming out uncovers what was never drawn, then a redraw (130 to
   190 ms of raster) and a pop to sharp at every pause. Drag is fine
   (nothing is redrawn); zoom is jerky. No lighter SVG fixes the
   pattern.
6. **One large picture instead is worse.** A 64-megapixel render of
   the map cost Chrome about 2 s of decoding whenever the zoom
   crossed certain sizes.
7. **Inline the SVG in the page and zoom by its viewBox.** Each frame
   the browser draws only what is on screen, at the screen's own
   scale: no stretching, no pop. It costs one full draw of the
   visible content per frame, so it is smooth only if that fits in
   16 ms. Zoomed in, culling makes it cheap; at wide views every
   element is on screen.
8. **A field of tiny shapes is the GPU's job, not the SVG's.** At wide
   views 68,775 star circles cost 33 ms a frame; without them the
   rest of the map took 17. Regrouping the circles into ten `<path>`
   elements made no difference: the shapes themselves are the cost.
   Drawn by WebGL 2 as instanced quads on a canvas under the SVG,
   the whole map ran at 17 ms a frame at every zoom.
9. **Draw only when the view changes.** No loop at rest: a drag asks
   for one animation frame per pointer move, and a zoom glide asks
   for the next frame only until it reaches its target.
10. **Pre-rendering is a choice, not the default.** Tiles are how
   online maps do it, and they make a view's cost independent of the
   map's complexity, but they are pictures. The owner of FITG
   rejected pre-rendering ("intellectually offensive"); live vector
   plus a GPU layer met the need. Keep tiles as the fallback, and
   ask before using them.

## The pipeline

1. **Emit** the map as SVG with live text (the project's own
   emitter). Lint it.
2. **Outline** for shipping, by a command with parameters:
   `fitg svg outline IN OUT [--inkscape PATH]` with the Inkscape path
   from the flag, else an environment variable, else the macOS
   application. It refuses a missing Inkscape, a missing layout font,
   output with any `<text>` left or failing the lint, and writes
   nothing on refusal: convert into a temporary folder, check, then
   move. Print the Inkscape version it ran.
3. **Build the page with the SVG inlined:** parse it as XML, take its
   root, remove its `width` and `height` (the viewer sizes it), set
   `id`, `role="img"`, `aria-label`, `preserveAspectRatio="xMinYMin
   meet"`, and insert it into the page document as a fragment. Put
   the map's size in its own units on the viewer element as data
   attributes. Do not ship the SVG file beside it as well: that sends
   the map twice.
4. **Refuse a stale outlined file:** the site build fails when the
   outlined SVG is missing or older than the emitted one, naming the
   command to run.
5. **Rake tasks:** `site:outline` (art, then outline),
   `site:build` (outline, then build, to open from disk), and the
   deploy task depending on the outline step.

## The viewer (about 300 lines of plain script)

- **State:** the screen position of the map's origin (x, y, CSS
  pixels) and the screen pixels per map unit (scale). The viewBox is
  `[ox - x/scale, oy - y/scale, width/scale, height/scale]`, where
  ox, oy is the SVG's own viewBox origin.
- **Zoom glides:** wheel and buttons set a target scale and an anchor
  (the pointer, or the centre). Each frame multiplies the scale by
  `(target/scale)^0.3` and moves x and y so the anchor's map point
  stays under it: `x = ax - (ax - x) * ratio`. Snap when within
  0.2%. Wheel delta: `exp(-deltaY * 0.0015)`, and a line-mode delta
  (Firefox, `deltaMode === 1`) times 16.
- **Drag:** move x and y by the pointer's motion at once, with pointer
  capture; one frame per move.
- **Clamp:** centre the map along an axis where it is smaller than the
  window; otherwise keep it from leaving the window.
- **Limits:** fit-to-window as the minimum, and a maximum in screen
  pixels per unit chosen for the map (4 for FITG's).
- **The GPU layer:** at load, read the dense layer's shapes from the
  inlined SVG (FITG: the circles of four tiles in `<defs>`, placed by
  1,965 `<use>`, both `href` and `xlink:href`), remove the layer (and
  the ground rectangle under it) from the SVG, and draw them on a
  canvas inserted under the SVG: clear to the ground colour, then one
  instanced quad per star. The fragment shader covers a disc with a
  one-pixel coverage ramp centred on its edge, in device pixels;
  measured against Chrome's own SVG circles, that matched within
  0.3% brightness, where scaling each disc's ink to its exact area
  came out 1.6% darker. Size the canvas to its box times
  `devicePixelRatio` on every draw. Draw the canvas and set the
  viewBox in the same function, so both reach the screen in the same
  frame. Without WebGL 2, with a shape the reader cannot place (a
  transform, an unreadable fill), or on context loss, leave or put
  back the SVG's own layer.

## Measuring (do this first, and again after every change)

All in `.development/plans/map-render-bench/` of the reference
project; Playwright with `channel: "chrome"` uses the installed
Chrome, and headless Chrome on a Mac draws on the GPU (check the
WebGL renderer string: "ANGLE … Metal … Apple M1 Max"). WebKit and
Firefox through `playwright install webkit firefox`.

- **One draw per file** (`bench.html`, `run.mjs`): serve a folder over
  local HTTP (a `file://` canvas is tainted), load each SVG as an
  image, time its decode, then draw it whole into a canvas at 0.25,
  0.5, 1 and 2 times and read one pixel back to force the raster;
  first draw (cold) and best of three (warm). Build each layer alone
  (`--only LAYER`) and time it against the empty-ground floor.
  Firefox reuses a drawn SVG, so read its cold numbers.
- **Frames under a gesture** (`viewer.mjs`): the real page at 1440 by
  900 and a device scale of 2; trackpad-like wheel steps every 16 ms,
  rests, a drag; every `requestAnimationFrame` interval and every
  long task, per phase. This shows main-thread cost only.
- **The browser's own drawing** (`trace.mjs`): a Chrome trace of the
  same gesture, summing `RasterTask` and image-decode time per phase.
  This is what showed the `<img>` viewer's redraw at each rest. A
  trace of a slow map can exceed 512 MB and fail to read back; trace
  shorter gestures then.
- **A scripted viewBox zoom** (`inline.mjs`, `inline.html`): an SVG
  inlined and zoomed frame by frame between set scales, with
  variants (a layer removed, shapes regrouped) as query parameters.
- **Same look** (`compare.mjs`): screenshots of the old and new page
  at the same view, side by side with the difference times 8, and
  crop brightness; and **follows the view** (`follow.mjs`): keep the
  SVG's own shapes, recoloured, over the canvas's, and shoot during
  glides, a drag and after a resize, counting pixels where the two
  disagree.
- **Fidelity of outlines:** render text and outlined maps with
  `rsvg-convert` and `magick compare -metric RMSE -fuzz 10%`; then
  `-compose Src` into a mask and `-trim info:` for where they differ.

## Traps

- An SVG inlined in a page shares the page: a `<style>` inside it
  styles the whole page, and its ids can collide with the page's.
  Check both before inlining.
- A page meant to open from disk cannot `fetch` its SVG (`file://`
  is refused); inline it at build time instead.
- Inkscape's plain output spreads a `<use>`'s attributes over lines
  and may write `xlink:href`; parse it as XML, never with a regex.
- WebGL point sprites have a maximum size; instanced quads have none.
- The outlined file is several times larger (FITG: 4.8 MB, 948 KB
  gzipped, against 908 KB and 122 KB): Inkscape writes eight
  significant digits and an id on every glyph. It costs download
  only, not drawing. Rounding to two decimals and dropping the ids
  would cut it; defining each glyph once and placing it by `<use>`
  cuts more but `<use>` has its own cost, so measure first.
- Sub-pixel shapes twinkle in motion: a disc under half a device
  pixel lights its pixel by how near the pixel's centre it falls, so
  a moving field of them flickers even when every frame is on time
  (FITG-0067, open). A floor size with coverage scaled by true area
  is the usual cure; it changes the look at rest slightly, so
  compare.
- A gate that runs in CI must not need Inkscape, the layout font,
  xelatex or a GPU: stub the shell in specs, and keep the outline
  step in the local build.

## Non-negotiables

- Measure before choosing a remedy, layer by layer, in the target
  browser, against an empty-layer floor; write the numbers down
  with the method so they can be rerun.
- The emitted SVG stays the source; every later form (outlined,
  inlined, GPU-drawn) is made from it by a tool, never by hand.
- No pre-rendered pictures or tiles without the owner's say.
- Every claim about smoothness is checked by the owner on their own
  machine; a bench can miss what an eye sees (the flicker).

## Model classes

- **Opus:** the measuring, the diagnosis, the viewer and the GPU
  layer (the WebGL work, with its side-by-side and follow checks, was
  one Opus agent's job in about 35 minutes).
- **Sonnet:** the outline command and the site build changes, from a
  written ticket, with specs.
- **Fable:** a renderer for the whole map on the GPU (Vello, or
  tessellation once and WebGL), if live SVG plus a GPU layer is ever
  not enough (FITG-0063).
