# silicium

**A procedurally generated silicon crystal, painted in watercolour, in the margins of a LuaLaTeX document.**

silicium fills the wide side margin and the foot of each page with a ball-and-stick
diamond-cubic silicon lattice seen in a slightly tilted perspective. Toward the text it
dissolves softly, and on a page whose text ends early it rises into the space below.
Scattered through it are colour centres, the point defects in silicon that emit at telecom
wavelengths: lone substitutional carbon and the T, G, C and I centres.

Nothing in the margin is an image. Every atom and bond is computed in Lua at shipout and
written straight into the PDF as path operators, in the watercolour hand of Kevin Raymond's
[florilegium](https://github.com/kevinraymond/florilegium), on which this package is built.

![Four pages of the example document](gallery/pages.png)

![A close-up: a G centre, a lone carbon and a T centre beside the page number](gallery/detail.png)

## Quick start

```latex
\documentclass[twoside]{article}
\usepackage[a4paper,inner=2.5cm,outer=6.2cm]{geometry}
\usepackage{silicium}
\siliciumseed{7}   % optional: another seed, another crystal
\begin{document}
...
\end{document}
```

Compile with **LuaLaTeX** (`lualatex yourfile.tex`); pdfLaTeX stops with "silicium needs
LuaLaTeX". In VS Code's LaTeX Workshop, put `% !TEX program = lualatex` on the first line,
or use latexmk with the repository's `.latexmkrc`, which runs LuaLaTeX even under
`latexmk -pdf`. The crystal grows in whichever side
margin is wider, so a two-sided document gets it on the outer side of every page; an outer
margin of 5–6 cm suits it best. The option `nomargin` loads the package without drawing,
for quick drafts. The same seed always gives the same pages.

### Options

Give them when loading the package, or change them later (in the preamble, or in the text
for the pages that follow) with `\siliciumset{...}`:

```latex
\usepackage[depth=6, fade=0.5, roughness=2, concentration=1.5, centres={T,G}]{silicium}
\siliciumset{concentration=0}   % no more defects from here on
```

| option | default | what it does |
|---|---|---|
| `scale` | `1` | size of the balls and sticks on the page, times the default (0.6 cm per Å): `0.6` a finer lattice, `1.5` a coarser one. Defects stay one per seventy atoms, so smaller atoms bring more of them |
| `depth` | `4` | atomic planes in the slab; at least 2 (one more cubic cell is always drawn faintly behind it) |
| `fade` | `1` | strength of the wash toward the text: `0` none (full colour up to the ragged edge), larger values a wider, paler wash |
| `roughness` | `1` | roughness of the ragged dropout edge: `0` a smooth curve, `2`–`3` very broken |
| `concentration` | `1` | defect concentration, times the default (about one per seventy atoms); `0` no defects |
| `centres` | all | which centres to draw: a list of `Cs`, `T`, `G`, `C`, `I`, `HCCH` (e.g. `centres={T,G}`), or `all` (all six, the default), or `none`; `centers` works too |
| `hcch` | `both` | the HCCH centre's form: `iso` (alias `cis`), `trans`, or `both` (each one at random) |
| `spread` | off | two-sided documents: one crystal per spread, across the spine (see below) |
| `nomargin` | — | draw nothing (quick drafts) |

Bad values are reported as warnings in the log and the default is kept.

### Across the spine

For a bound book, `spread` paints each spread (an even page on the left, the odd page
after it on the right) as one crystal. It fills the two inner margins and runs over the
spine, so the two halves join when the book lies open. A band runs out from the spine
under each page's text, and on a short page the crystal rises into the empty space as
usual. Give the document wide inner margins:

```latex
\documentclass[twoside]{book}
\usepackage[a4paper,inner=6.2cm,outer=2.5cm]{geometry}
\usepackage[spread]{silicium}
```

![Pages 2 and 3 of the example with spread and the margins swapped](gallery/spread.png)

A page is shipped out before the page facing it is set, so each page writes where its text
ends to the `.aux` file, and its partner reads that back on the next run. As with
cross-references, the crystal joins across the spine once a second run has been made. If
a page changes, LaTeX warns "rerun to get the crystal joined across the spine", and latexmk
reruns on its own. Defects keep a centimetre clear of the spine so the binding doesn't swallow
them. In a one-sided document `spread` is ignored, with a warning.

`silicium-example.tex` is a four-page example that describes the package, the crystal and
the defects; build it with `lualatex silicium-example.tex`.

Requirements: LuaLaTeX (TeX Live 2023 or later), `pgfcore` (pgf) and `eso-pic`.

## The crystal

- Diamond-cubic Si, a = 5.431 Å, drawn at 0.6 cm per Å, seen along [1-10] with [001] up,
  the camera turned a little differently on every page.
- A slab of four (2-20) atomic planes painted far to near, with one more cubic cell behind
  it in the faintest wash, so the crystal reads as deep.
- Each sphere is built the way florilegium paints a petal: many weak multiplied glazes,
  granulation, curved brush strokes, the light lifted out as paper, the paint pooled along
  the shadowed edge. Bonds are a pale neutral gray.
- Toward the text the crystal dissolves along a ragged edge and washes out toward the
  paper; no bond is drawn with only one end. On short pages the crystal rises 40–70% of the
  way up the empty space under the text, its top edge far more jagged than the margin's
  sides (scaled by `roughness` too). Footnotes that LaTeX sets at the foot of a short page
  get a clear patch of their own, as the page number does.

## The defects

![Each defect close up, in two orientations](gallery/defects.png)

| centre | structure | ZPL |
|---|---|---|
| C<sub>s</sub> | a lone substitutional carbon | — |
| T | (C–C)<sub>Si</sub>–H: a carbon pair on one site, an H on one carbon, perpendicular to the plane of its two Si neighbours | 1326 nm |
| G (B form) | C<sub>s</sub>–Si<sub>i</sub>–C<sub>s</sub>: two carbons bridged by a buckled Si interstitial | 1278 nm |
| C | C<sub>i</sub>–O<sub>i</sub>: a four-membered Si–C–Si–O ring, C and O each bonded to one more Si | 1570 nm |
| I | a T centre with an interstitial O in a nearby Si–Si bond | 1284 nm |
| HCCH | a T centre with an H on each carbon, each perpendicular to its own carbon's Si–C–Si plane; iso and trans are the two mirror-image twists (H–C–C–H dihedral +90° / −90°) | — |

The geometry is idealized (round bond lengths, nearest neighbours moved), following the
structures in the literature. Each defect is written once around a lattice site and turned
by one of the site's 24 symmetry operations, so every equivalent orientation can occur;
orientations that show it clearly from the camera are preferred. Defects sit in the front
planes, about one per seventy atoms, in full colour where there is room; at a high
`concentration` they spread into the wash too, as pale as the atoms round them. The W
centre (three self-interstitials) is left out for now: it is very hard to see in a
one-colour silicon lattice.

The selection of centres follows A. J. Snedker-Nielsen et al., *Adv. Optical Mater.* **14**,
e71387 (2026). Structures: Safonov et al., PRL 77, 4812 (1996) and Bergeron et al., PRX
Quantum 1, 020301 (2020) (T); Song et al., PRB 42, 5765 (1990), Beaufils et al., PRB 97,
035303 (2018) and Deák et al., Nat. Commun. 14, 361 (2023) (G); Magnea et al., APL 45, 60
(1984) (C); Gower et al., Mater. Sci. Forum 258, 289 (1997) (I).

## Files

| file | what |
|---|---|
| `silicium.sty` | the LaTeX layer: options, `\siliciumseed`, the shipout hook |
| `silicium.lua` | the margin: page geometry, regions, the slab, the dissolve, short pages, placing defects |
| `silicium-lattice.lua` | diamond-cubic geometry on exact integer sites, bonds, the 24 site symmetries |
| `silicium-camera.lua` | orientation and a hint of perspective |
| `silicium-scene.lua` | painting far to near, each item from its own random stream |
| `silicium-paint.lua` | the watercolour atom and bond |
| `silicium-defects.lua` | the colour centres and how they are oriented |
| `silicium-ink.lua` | the drawing core, from florilegium (see Credits) |
| `silicium-example.tex` | the example document |
| `tests/lattice.lua` | geometry checks, no TeX: `texlua tests/lattice.lua` |
| `dev/` | development sheets: `lualatex -output-directory=build dev/defects.tex` (also `sheet.tex`, `block.tex`) |

## Credits

**silicium is built on [florilegium](https://github.com/kevinraymond/florilegium) by Kevin
Raymond**, a LuaLaTeX package of procedurally grown, watercoloured botanical page margins
(MIT License). Without it this package would not exist:

- `silicium-ink.lua` is florilegium's drawing core, `florilegium-ink.lua`, adapted: the
  seeded mulberry32 generator, the 1-D gradient noise and fbm, the OKLCH tone ramps, the
  affine transform stack, the path builders (`smooth`, `taper`, `ribbon`, `blade`, `blob`),
  the multiplied, semi-transparent glazes and the way it is all written straight into the
  PDF as one literal. Its copyright notice is kept in the file and in `LICENSE`.
- The watercolour sphere follows florilegium's petal: weak glazes rather than strong ones,
  granulation, brush strokes, light lifted out as paper, paint pooled at the edge.
- How the margin is measured from TeX's page dimensions, put on the outer side of a
  two-sided document and drawn at shipout through `eso-pic`, and the idea of reading where
  the text ends to fill a short page, all follow florilegium.
- florilegium's handoff notes and documentation were the guide throughout.

Many thanks to Kevin Raymond and to all of florilegium's maintainers and contributors for
a beautiful package and for documenting it so generously that it could be learned from.

Through florilegium's core, silicium also uses Björn Ottosson's Oklab colour space and
Tommy Ettinger's mulberry32 generator (both public domain).

## License

MIT; see `LICENSE`. `silicium-ink.lua` is derived from florilegium's `florilegium-ink.lua`,
copyright (c) 2026 Kevin Raymond, also under the MIT License.
