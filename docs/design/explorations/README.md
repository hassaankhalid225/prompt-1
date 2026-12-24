# Design explorations

Three visual directions were built as static pages with real fonts, screenshotted, and scored
by two independent reviewers (`critics.json`). Both picked **Ink & Ember**. The reasons and
the fixes they asked for are in `docs/06_DESIGN.md`.

| Folder | Direction | Result |
|---|---|---|
| `ink-and-ember/` | Paper, ink and one ember accent; the line under a row is its score | Chosen |
| `bazaar-signal/` | Vermilion, teal and lime; one shape per status | Not chosen: too loud for all-day use and for client documents |
| `quiet-instrument/` | Grey and petrol; one row, one command line | Not chosen: well made but generic |

Each folder has `index.html` (the board), `frame-*.png` (screenshots at twice the screen size),
`shoot.js` (takes the screenshots) and `contrast.js` (prints the measured contrast ratios).

The boards were built before the owner's instruction of 2026-12-24 to make the product
English only. Each board had a sixth frame in Urdu; those frames and the Urdu fonts were
removed, so the sixth frame in `index.html` no longer renders correctly. The chosen direction
was then rebuilt for the new scope in `docs/design/reference/`.
