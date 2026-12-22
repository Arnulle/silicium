# silicium — handoff notes

**Status 2026-11-11: finished first version, the user is satisfied.** Packaged as a
repository: `README.md` (pictures from `gallery/`, quick start, defects, generous credits
to Kevin Raymond and florilegium), `LICENSE` (MIT, with Kevin Raymond's copyright line
for `silicium-ink.lua`), `silicium-example.tex` (four pages: the package described, a
short page before the credits, references), `dev/` (the look-development sheets, loaded
with `dofile("dev/...")`, built into `build/`), `tests/lattice.lua`. `build/` and `scratch/`
are git-ignored; the iterations of the margin test document were deleted. Gallery images:
`gallery/pages.png` (the example's four pages at 60 dpi), `gallery/detail.png` (page 3 at
150 dpi, `-x 0 -y 1050 -W 1240 -H 700`), `gallery/defects.png` (dev/defects.pdf at 110 dpi).
Rebuild them after a change to the look. Older notes below mention `scratch/` paths: the
margin test document is now the example, the sheets are in `dev/`. The example carries
`% !TEX program = lualatex` and `.latexmkrc` makes `latexmk -pdf` (VS Code's LaTeX
Workshop) run LuaLaTeX: under pdfLaTeX the package stops with "silicium needs LuaLaTeX".

**User options (2026-11-11, the user's list):** `\usepackage[depth=, fade=, roughness=,
concentration=, centres={...}, nomargin]{silicium}` and `\siliciumset{...}`, through the
kernel's `\DeclareKeys[silicium]` / `\ProcessKeyOptions` / `\SetKeys` (a braced list in the
package options arrives whole). Each key calls `silicium.option(key, text)` (detokenized,
`\luaescapestring`ed), which validates, warns via `luatexbase.module_warning` and keeps the
default on a bad value; the Lua module is loaded before the options are read.
`depth` -> `M.PLANES` (min `M.MINPLANES` 2); `fade` -> `M.FADE` (wash amplitude
0.95 min(1, F), width `M.WASH` max(0.3, F)); `roughness` -> `M.ROUGH` (scales the edge
warp); `concentration` -> `M.CONC` (count x C, cap 6 max(1, C), spacing `M.APART` / sqrt C);
`centres` (alias `centers`) -> `M.CENTRES` (a set; aliases cs, c_s; `all`, `none`; W and
unknown names warn). Supporting changes, the default's pages unchanged: the plane fade
steps `BACKFADE / max(3, PLANES-1)` (a 2-plane slab keeps its host plane in colour); hosts
are chosen by the atom's room (`deep[n]`, in dissolve widths), not its fade, so a strong
`fade` does not empty the page, stepping in from 0.97 to 0.8 to 0.65 `WASH` until there are
4 candidates per wanted defect (roughness=0 and depth=2 emptied full pages before); the
count is taken from the front four planes (scaled up for a thinner slab), so concentration
means the same at any depth. Unknown keys warn (`\silicium@unknown`, expl3).

**Footnotes (2026-11-11, the user's final test):** `M.textbottom` returns the text's end and
`islands`: the body is split into blocks of lines/rules at gaps over `M.SPILL`; the first
block is the text, later ones (a footnote LaTeX sets at the foot of a short page's text
block, bottom floats) each get a clear rectangle across the text width (GAP/GAPV padding,
dissolve 1.3/0.9 like the page number), so the crystal fills the gap and wraps round them.
On a full page a footnote is part of the one block, as before. The example has a footnote
on page 1 (full) and page 3 (short); the log line says "N footnote block(s) wrapped".

**HCCH (2026-11-11, the user; in the default set since 2026-12-18, the user):** a T centre with one H
on each carbon, each H perpendicular to its own carbon's Si-C-Si plane (the user chose
this over coplanar cis/trans): Ca's H along (1,-1,0), Cb's along s(1,1,0), 90 degrees apart
down the C-C axis; iso s = +1 (dihedral +90), trans s = -1. Kinds `HCCH_iso`/`HCCH_trans`;
`defects.NAMES` lists the user-facing names (ORDER the default set, now all six, so the
default pages' defects changed on 2026-12-18), `defects.resolve` maps HCCH to a form by
`defects.HCCHFORM` (option `hcch=iso|cis|trans|both`; both draws from the defects' stream
only when HCCH is picked).
The dev sheet (`dev/defects.tex`) shows both forms.

**Defect placement (2026-12-18, the user, after concentration=10 at scale=0.2 put every
defect in one strip):** the host's paper-edge clearance `M.EDGE` and its atoms' 0.5 cm
(`inside`) are times `M.SIZE` (the spine's `M.SPINE`/0.4 are not: the binding hides a fixed
width); the wash fallback steps on past 0.65 to 0.45, 0.25, 0 `WASH` (the crystal's ragged
edge), so a high concentration spreads through the wash, each defect as pale as its host.
At the default concentration only page 1 of the example changed (one HCCH moved, still in colour).

**Scale (2026-12-18, the user):** option `scale` -> `M.SIZE` (min 0.2), the camera's cm/Å is
`M.SCALE * M.SIZE`. Scaled with it, being an atom's or a bond's length on the page: the
crystal box's pad past the paper (0.4 cm), the spread's paint window (1.8 cm), the
defects' spacing `M.APART`; the per-page cap grows by max(1, 1/SIZE^2) so a fine lattice
keeps one defect per `PERDEFECT` atoms. Page geometry (dissolve widths, `EDGE`, `SPINE`) stays in
cm. scale=1 output identical (all factors exactly 1).

**Spreads (2026-12-18, the user: the gutter column):** option `spread` (`M.SPREAD`, twoside
only; one-sided warns and draws per page). Spread `sp = pageno // 2` (even page left), seed
`docseed*7919 + 2 sp + 100003`; both pages build the whole spread's crystal in spread x
(left page 0..pw, right pw..2pw, spine at pw, camera looking at the spine, yaw sign by
spread parity) and each paints its half (`window` = page ± 1.8 cm, transform shifted by
`-ox`). `silicium.lua` is now `regions` (one page's rectangles, `ox` offset; left page
`left=false`, so the crystal is on the inner side), `jagged`, `crystal` (warp, camera,
lattice, dissolve, pepper, paint) and `single` / `spread`; default pages are **byte-identical**
to before (checked with SOURCE_DATE_EPOCH + FORCE_SOURCE_DATE, md5 of the PDF). The
partner's text end and islands come from the previous run: `\silicium@record` (from
`tex.sprint` at shipout) writes `\silicium@page{shipout n}{tb}{islands}` to the .aux,
`M.remember` reads it, `M.check` (hook enddocument/afterlastpage) warns "rerun" when a
record changed; no record = a full page (page 1's phantom partner, a last even page).
Records are rounded (%.3f) and both pages use the rounded values, so the halves match.
Short-page jagged tops weigh in on their own page, fading out 2 cm past the spine.
`M.pepper` takes `g.spine` (hosts `M.SPINE` 1 cm, atoms 0.4 cm clear) and `g.pages` (cap x2).
Test: `scratch/spread.tex` = the example with `[spread]` and inner/outer swapped;
`gallery/spread.png` = its pages 2-3 at 60 dpi, joined.

**Jagged top on short pages (2026-11-11, the user):** the crystal's top edge under the
text is far more jagged than the sides: `top(x, y)` adds `M.SPILLJAG` 3.5 x (0.5 t1(0.45x) +
0.32 t2(1.9x + 0.4y) + 0.2 t3(5.5x + 1.5y)) to the warp, weighted by dy/(dx+dy) from the
text rectangle (1 straight under it, 0 beside it), from its own stream `seed*104729+29` so
pages without a fill are byte-identical; that rectangle's vertical dissolve is `M.DISSOLVET`
1.0 (was 3.4, which smoothed any warp away). `roughness` scales it with the rest.

Procedurally generated silicon lattices (ball and stick) painted in watercolour, filling the
page margins of a LuaLaTeX document the way florilegium's garden does. All geometry is
computed in Lua and written as raw PDF path operators; TeX does no arithmetic. The lattice
is diamond-cubic Si seen in a slightly tilted 3D perspective, seeded, with point defects
(colour centres) placed procedurally in it.

Status (2026-11-11, later): phases 0-4 done, phase 5 begun. The user approved the margin
("looks good now") and asked to start peppering in defects. `silicium-defects.lua` has the
framework and C_s, T, G (B form), C and I (the user confirmed T and G look right and
described C and I with renders, 2026-11-11); W is on hold (three self-interstitials: too
hard to see in this illustration, the user's call). Density is right as it is (the user). Specimen sheet: `lualatex -output-directory=build dev/defects.tex` (each
kind close up, two orientations). Defects in the margin: `M.pepper` in `silicium.lua`.

Defects (phase 4): a kind is written once around a host on sublattice A (neighbors n1..n4
= q(±1,±1,±1) with an even number of minus signs) and turned by a Td operation, inverted on
a B site; `atoms(op, sub)` (its own atoms, for scoring), `fits`, `build` (rewrites the
lattice, returns the atoms it added). `defects.orient` scores every fitting operation by
the smallest page distance between the defect's atoms, cut to a quarter per atom a nearer
lattice atom would hide, and draws one within 75% of the best. Drawn bond lengths:
Si-C 1.95, C-C 1.38, C-H 1.25 (longer than the real 1.09 so the H shows), C-Si_i 1.76,
the C ring's Si-C 1.85, Si-O 1.62.
C centre (C_i-O_i): host A and n1 = B lose their bond; C and O both bridge them (the
4-ring A-C-B-O in the (1-10) plane through them, C on the (1,1,-2) side); C also bonds X =
q(2,2,0) (B's neighbor, whose bond to B it takes), O bonds Y = n4 (A's, likewise). A kind
may give `face` (a ring's normal): orient multiplies the score by 0.25 + 0.75 |n . fwd|,
so the ring is seen face on. I centre: a T centre plus an O_i in the bond S1-S2, S1 = n2
(the bare carbon's Si), S2 = q(0,-2,-2); S2 pushed out 0.55 Å, O bent off the bond toward
(2,-1,-1). The specimen sheet's clusters are margin-like (one plane in front of the host,
planes behind fading): with planes in front of the host the rings were unreadable, and a
host on the front plane fits nothing (its n3 is in the plane in front).
`fits` needs the host and the neighbors it uses present and still Si, not their own
neighbors (in a 4-plane slab those may lie outside it: an early check that asked for them
made nothing fit). Placement (`M.pepper`, stream `seed*7919 + 503`, so the crystal is
unchanged): hosts on the two front planes, outside the wash (fade < 0.06), four
neighbors, `M.EDGE` 1.5 cm from the paper's edge (and every atom of the chosen orientation 0.5 cm
inside the paper: `inside` passed to `defects.put`/`orient`, which drops orientations that
break it; an earlier blanket 2.2 cm emptied half the pages), `M.APART` 2.5 cm apart, about one per
`M.PERDEFECT` 70 atoms (1-6 a page), kinds by `defects.WEIGHTS` (Cs 4, T 4, G 3, C 3, I 2), a kind
drawn is half as likely for the rest of the page. Added atoms take their host's fade.

Faint back planes (the user, 2026-11-11, "at least for a test"): `M.BACKPLANES` = 3 more
planes (one cubic cell) behind the 4-plane slab, on the side away from the viewer (`away`),
their base fade `M.BACKFAINT` 0.9 to 1.0, fainter than the slab's back face (0.8). The
defects' count is taken from the slab's atoms only, so the faint planes do not add
defects. A full page: ~300 atoms, ~2.3 MB of operators (1.5 without). `M.BACKPLANES = 0`
gives the margin as before.

Earlier status (2026-11-11): phases 0-3 done. Phase 1's look approved by the user (watercolour,
colours, highlights; asked for faster depth fade and neutral gray, paler bonds, both done).
Phase 2: lattice, camera, painter's-algorithm scene, `tests/lattice.lua` (run
`texlua tests/lattice.lua`, 20 checks). Phase 3: the margin (`silicium.sty`,
`silicium.lua`), first pass awaiting the user's review. Next: phase 4, the defect framework.

Third pass (the user, 2026-11-11): density 0.75 of the second pass, done as a slab of a
fixed `M.PLANES` = 4 atomic (2-20) planes (i - j = m0, m0+2, ...; 1.92 Å apart) instead of
a thickness (2 cells held 5 or 6 planes by where the slab fell, so a thickness gave pages
of different density); the inner edge washed out toward the paper over `M.WASH` = 1.25
dissolve widths (fade 0.95 (1 - smooth(room / WASH))^0.8), wider than the zone the atoms
thin out in, so the last atoms are already pale; on a short page the crystal under the text
rises only `M.RISE` = 40-70% (random per page) of the free height, its top edge dissolving
as softly as the sides. A full page: ~175 atoms, ~1.5 MB of operators.

Fourth pass (the user, 2026-11-11): the edge jagged, not smooth: the warp of `room` has a
second, finer fbm (0.11 x two 2-octave noises at ~3 per cm, on skewed coordinates) beside
the broad one (0.24 x 3-octave at 0.6 per cm), still vanishing at the edge itself. **No
bond is drawn with only one end**: dissolved atoms take their bonds with them (the loose
half bonds of the first passes are gone; `scene.draw` still accepts `dangling` but the
margin passes none), and an atom left with no bond at all is removed too.

The margin (agreed with the user 2026-11-11; second pass the same day): a slab 2 cubic
cells thick cut along (1-10) planes, 0.6 cm/Å (first 0.3; the user asked for atoms twice
the size and slightly lower density), filling the wider side margin and a footer band
that rises to just under the text (`M.GAPV` 0.3 cm) and runs 50-70% of the text width,
running off the paper. The first pass's band (under 1.9 cm tall) was too small. Regions
are the complement of rectangles (the text and above it, the page number's patch, the
other side margin, past the band's end), each with its own dissolve widths (`wx`, `wy`):
sideways `M.DISSOLVE` 3.4 cm, below the text `M.DISSOLVEV` 1.4 cm, so the band stays
full. Presence is a smoothstep of the distance in those units, warped by fbm; a site stays
when its own hash < presence; kept atoms fade with 1 - presence; bonds to dissolved atoms
are drawn loose as half bonds. **Short pages**: at shipout `M.textbottom` finds the text
block in `\ShipoutBox` (the vlist `\textwidth` wide and `\textheight` tall) and walks it
(`node.effective_glue`) to the last line's depth; a page whose text ends more than
`M.SPILL` = 2 cm above the block's foot drops the band's end, so the crystal fills the room
under the text across the text width, as florilegium's garden does. Each page turns the
camera differently (yaw 14 ± 5 toward the text side, pitch 11 ± 4, the crystal's phase
random). Nothing is mirrored: the crystal is laid out in real page coordinates so the light
stays upper left. Traps met: (1) the edge warp must vanish at the edge or atoms land in the
text; (2) fade by the slab's own layers (`base`), not camera depth, which a pitched camera
turns into a gradient down the page; (3) the viewer must be far (`M.DIST` 700 Å): at 200 Å
the view angle varied 14 degrees down a page and the atoms stacked into rows at the foot.
Test document: `lualatex -output-directory=build silicium-example.tex` (twoside, 6 pages
with two short ones, ~15 s; a full page ~250 atoms and ~2.5 MB of operators, a short page
~600 atoms). If the PDF is open in a viewer Windows locks it: build with
`-jobname=margin2` instead.

Test pages (build from this folder; scratch Lua is loaded with `dofile`, since LuaTeX's
`require` searches only through kpse and ignores `package.path`):
- `lualatex -output-directory=build dev/sheet.tex`: atoms per element, sizes, depths, bonds.
- `lualatex -output-directory=build dev/block.tex`: four lattice blocks through the
  camera (~11 s, 7.5 MB of operators).

Look (phase 1): the atom follows florilegium's petal recipe: many weak multiplied glazes
(8 / 4 / 2 by level of detail), granulation, curved brush strokes, paper lifted in soft
layers for the light (the user likes the highlights), the edge restroked wide and soft
inside the clip for pooling. Bonds are one neutral gray (`paint.BOND`), paler than the atoms,
every stroke one `ink.taper`. Depth fade `0.9 * depth^0.85`.

Size: ~5.5 KB of PDF operators per atom with its bonds at medium detail (was 14 KB before
bonds became tapers and medium detail was thinned). A thick block reads as clutter and
costs bytes: the margin should be a thin slab (1-2 cells along the view). Culling atoms
almost wholly behind a nearer one saves little in a turned view (a few percent).

## Origin and licence

The watercolour core comes from **florilegium** by Kevin Raymond (MIT,
https://github.com/kevinraymond/florilegium, local clone `../florilegium`). We copy
`florilegium-ink.lua` as `silicium-ink.lua` (keep its copyright line, add ours, credit him in
the README) and drop its one dependency (`M.pgfrng = require("florilegium-pgfmath")...`,
which is LPPL and not needed). Florilegium itself is left untouched; read its `CLAUDE.md`
for how it does things (margin geometry, shipout hook, regions, level of detail, traps).
Every Lua module here is `silicium-<part>.lua` so it never collides with florilegium's files
or a user's own (TeX finds files by bare name; `require` keeps one module per name).

## Decisions (the user, 2026-11-11)

- **Placement**: the lattice fills the margins, like florilegium's garden (side margin
  column + footer band, mirrored on two-sided pages).
- **View**: slightly tilted 3D perspective. Atoms fading or vanishing in the distance is
  fine.
- **Colour per element**, all as watercolour washes:
  Si a weak orange; O a pale cyan; C dark; H pale. (N, for the CN centre, not yet chosen.)
- **Defect geometry**: idealized descriptions, not DFT coordinates. Doesn't have to be
  scientifically precise, but structures follow the literature.
- **Separate package**, not a fork of florilegium.

## Toolchain (this machine)

- **TeX**: TeX Live 2025 at `C:\texlive\2025` (LuaHBTeX 1.22), a custom scheme. TL 2025 is
  frozen, so plain `tlmgr install` refuses ("older than remote repository"). Install from the
  frozen archive per command:
  `tlmgr.bat --repository https://ftp.math.utah.edu/pub/tex/historic/systems/texlive/2025/tlnet-final install <pkg>`
  Added 2026-11-11: eso-pic, latexmk, l3build, microtype, standalone.
  The first `lualatex` run of a document is slow (font cache, ~1 min); later runs are fast.
- **Looking at output**: poppler in conda env `texview`:
  `C:\Users\gfz306\AppData\Local\miniconda3\envs\texview\Library\bin\pdftoppm.exe -png -r 150 file.pdf out`
  then read the PNG. `-r 300 -x -y -W -H` for crops. Always look before calling a change good.
- No Docker, no `make` on this machine. `python` on PATH is the Windows Store stub; use a
  conda env's interpreter by full path if Python is ever needed.
- Scratch documents and renders go in `scratch/` (to be git-ignored).
- Pure-geometry tests run in `texlua` with no TeX (coordination, bond lengths, defect
  overlap).

## Planned architecture

| file | role |
|---|---|
| `silicium-ink.lua` | copied florilegium ink core: mulberry32 rng, 1-D noise/fbm, OKLCH tone ramps, affine transform stack, `blob` (noise-edged shape), `taper`/`ribbon`, fill/stroke with ExtGState opacity + multiply, layers, flush to one `pdf_literal`. Will need per-element ramps (florilegium has one ink + one accent). |
| `silicium-lattice.lua` | geometry only: diamond cubic, a = 5.431 Å; sites on exact integers in a/4 units (A: all even, sum 0 mod 4; B: all odd, sum 3 mod 4), `block{i0..k1, keep}`, `find`, `neighbors`, `bonds` (fixed order), `add_atom`/`remove_atom`/`add_bond`/`remove_bond`; `TD` (the 24 signed permutations with an even number of sign flips) and `apply(op, v, sub)` (inverted on a B site) to orient defects. |
| `silicium-defects.lua` | defect catalogue: each a motif relative to a host site — atoms removed/added/replaced, bonds broken/made, local displacements, its symmetry-equivalent orientations (one drawn by the rng). |
| `silicium-camera.lua` | `camera.new{dir, up, yaw, pitch, scale (cm/Å), dist (Å, nil = parallel), at, x, y}`; default along [1-10], [001] up, turned 14/11 degrees; `project(x,y,z)` -> page cm, depth Å, perspective factor. |
| `silicium-scene.lua` | `scene.draw(L, cam, {seed, rsi, bondw, near, far, cull})`: painter's algorithm; a half bond keyed at its own atom's depth + 1e-6, so painted just before it; ties broken by atom index (never `pairs()` order); each item its own rng stream (`seed*7919 + n*31`), so editing one atom never repaints another; atoms 80% hidden behind a nearer one skipped. |
| `silicium-paint.lua` | watercolour atom (noise-edged wash disc, multiply shading toward lower right, pooled darker rim, highlight left as paper, mottle) and bond (tapered ribbon, foreshortened; each half painted just before its own atom so spheres occlude bonds). Far = paler, smaller, less detail (florilegium's level of detail). |
| `silicium.lua`, `silicium.sty` | glue: page geometry from TeX dimens, shipout hook drawing the margin (florilegium's pattern: `\put(-\hoffset,\voffset)` from `\AtPageLowerLeft`), options (seed, density, defect mix), an inline `\siliciumlattice[...]` for testing. |

## Phases

0. Tooling — done 2026-11-11.
1. Look development: a sheet of atoms (each element) and bonds at several sizes and depths;
   settle the watercolour look before any lattice.
2. Lattice + camera + depth sort; `texlua` tests.
3. Painting the lattice: depth cueing, occlusion, LOD, determinism by seed; inline command.
4. Margin composition (regions as florilegium: column + footer band, fade toward the text
   edge) and the defect framework: substitution/insertion, orientation, placement rules (no
   overlap, not cut by the frame, prefer front, visible layers). First defect: lone C_s.
5. The colour-centre catalogue below.
6. Polish: optional legend/labels, docs.

## Phase 5: defect catalogue (plan only)

Scope (the user, 2026-11-11, narrowed the same day): lone C_s, T, G (**only the optically
active B form for now**; the dark A/C forms later), C, I, W. **Out of scope: the M centre, the
CN centre, and the extra Table F1 centres (X, H, C_i, P).** C_s–Si_i was wanted as an extra;
the Deák paper below does not describe such a complex, so ask before building it.
Idealized geometry. Reference paper:
A. J. Snedker-Nielsen et al., "Color Center Formation in Silicon-On-Insulator for On-Chip
Photonic Integration", Adv. Optical Mater. 14, e71387 (2026), doi:10.1002/adom.71387
(Table 1, Table F1, Fig. 1 insets; the insets follow Filippatos et al., J. Appl. Phys. 137,
230701 (2025)). Reference numbers [n] below are that paper's.

| centre | structure | notes for the drawing | literature |
|---|---|---|---|
| C_s (lone) — **done** | one C on a Si site | C–Si shorter than Si–Si (~1.9–2.0 Å vs 2.35); neighbours pulled in | standard |
| C_s–Si_i | C_s with a Si self-interstitial beside it | geometry to be confirmed with the user | — |
| T — **done** | (C–C)_s–H_i, 0.935 eV / 1326 nm | two C share ONE Si site (C–C pair, ~1.3–1.4 Å); each C bonded to two Si. **H on one C, perpendicular to the plane of that C's two Si neighbours; C–H bond drawn a little shorter.** The C–C pair can take many orientations; all equivalent variants may appear | Safonov et al. PRL 77, 4812 (1996) [30]; Bergeron et al. PRX Quantum 1, 020301 (2020) [6]; Dhaliah et al. PRMaterials 6, L053201 (2022) [40]; Clear et al. PRApplied 22, 064014 (2024) [26] |
| G (B form, emitting) — **done** | C_s–Si_i–C_s, 0.970 eV / 1278 nm | Deák 2023: "the two carbon atoms are substitutional, with a buckled bond-centre silicon interstitial between them"; the G line belongs to B | Beaufils et al. PRB 97, 035303 (2018) [4]; Deák et al. Nat. Commun. 14, 361 (2023) [34]; Song et al. PRB 42, 5765 (1990) (not in the paper) |
| G (A form) — later | C_s–C_i pair | Deák 2023: "a (C–Si)_Si pair on a lattice site (split interstitial), next to a substitutional carbon"; bistable with B (Song 1990) | Deák 2023, Fig. 1–2 |
| G (C form, dark) — later | (C–C)_Si | Deák 2023: "(C–C)_Si split-interstitial pair, oriented along the <001> axis"; the lowest-energy form, electronically unlike B, "does not show up in the PL spectrum" | Deák 2023, Fig. 1, 3; Table 1 (HSE06: 1A +0.02, 1B 0, 1C −0.16, 3C −0.48 eV) |
| C — **done** | C_i–O_i, 0.790 eV / 1570 nm | the user: a C–Si–O–Si ring. O_i near bond-centred (Si–O ~1.6 Å, Si–O–Si bent) | Magnea et al. APL 45, 60 (1984) [35]; Silkinis et al. PRB 111, 125136 (2025) [61]; Backlund & Estreicher Physica B 401, 163 (2007) [36] |
| I — **done** | C–C–H(O), structure uncertain, 0.965 eV / 1284 nm | a T-centre-like complex with an O nearby | Gower et al. Mater. Sci. Forum 258, 289 (1997) [28] |
| W — **on hold** | I_3, tri-interstitial Si, 1.018 eV / 1218 nm | Si only: three interstitials (Fig. 1 inset: a Si triangle); may need a slightly different orange to read | Baron et al. ACS Photonics 9, 2337 (2022) [7]; Coomer et al. Physica B 273, 505 (1999) [32] |

C_i (needed to understand G's A form; not a target itself): Deák 2023 calls it the
"(C–Si)_Si split interstitial" (a C and a Si sharing one site), diffusing by reorientation.
Deák 2023 is open access: Europe PMC PMC9870972 (nature.com redirects automated fetches to a
login). Its main text gives no bond lengths or point groups (maybe in its Supplementary Notes).

The user is an expert on these defects and will answer questions on composition and
orientation: ask rather than guess when a structure is unclear.
