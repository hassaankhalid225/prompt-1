# 06. Design: Ink & Ember

Status: written for Phase 1. The visual source is the reference board in
[`design/reference/`](design/reference/README.md); this file says what the rules are and why.
Where the two disagree about a value, `design/reference/tokens.css` wins. Where a drawing
and the requirements disagree about behaviour, `04_PRD.md` and `docs/prd/` win.

The board is HTML and CSS, not the app. Nothing here has been tested with users, on a real
device or with a screen reader yet (see section 12).

## 1. The idea

**Paper, ink and one ember accent, and every line means something.**

A freelancer's working day ends in documents: proposals, contracts, invoices. So the product
looks like good stationery, not like a dashboard. The signature idea is the **meaning line**:

| Where | What the line under it says |
|---|---|
| A lead | Its score. Length is the number; colour and weight are the band |
| "Why this score" | How each part adds up. Each bar starts where the last one ended |
| An invoice total | How much is paid |
| A proposal's validity | How much time is left |
| A scheduled send | How long you can still stop it |
| A pipeline stage | How many leads it holds, against the fullest stage |

The line replaces the divider that a list needs anyway, so it adds meaning and no clutter.
Status is an **ink stamp** (a double-ruled frame with an icon and a word), as on paper.

A line is never decoration. A divider that carries no value is always the 1 px `rule`.

## 2. How it was chosen

Three directions were built with real fonts and scored by two independent reviewers
(`design/explorations/critics.json`).

| Direction | Result |
|---|---|
| **Ink & Ember** | Chosen by both reviewers: one idea carried through every screen, calm enough for all-day use, and the strongest client documents |
| Bazaar Signal | Too loud for all-day use and for documents a client receives |
| Quiet Instrument | Well made but generic |

What the reviewers asked to be fixed, and what was done: score colours failed as small text
(now separate `line` and `text` colours per band, all text at 4.5:1 or more); reasons against
a lead looked disabled (now a minus sign and full-contrast text); desktop rows could not be
scanned for budget (now a real table); no unread state, band filter or quick actions (added);
a glow on the score (removed).

**What we took from current practice, and what we did not:**

- Floating glass controls, as in Apple's Liquid Glass, are used only for the phone bar and
  the command palette. [Nielsen Norman Group](https://www.nngroup.com/articles/liquid-glass/)
  describes legibility problems when content shows through controls, so our glass is 94%
  opaque and has an opaque fallback.
- Spring motion follows the spatial and effects split of
  [Material 3 Expressive](https://developer.android.com/jetpack/androidx/releases/compose-material3).
- Skeletons and empty states follow Nielsen Norman Group on
  [skeleton screens](https://www.nngroup.com/articles/skeleton-screens/) and
  [empty states](https://www.nngroup.com/articles/empty-state-interface-design/).
- Accessibility targets are [WCAG 2.2](https://www.w3.org/TR/WCAG22/) level AA.
- Not used: gradients, glow, purple-blue accents, emoji as icons, cards inside cards.

## 3. Colour

Two themes, each designed on purpose. **Paper** is the light theme, **Coal** the dark one.

| Role | Paper | Coal | Use |
|---|---|---|---|
| `bg` | #F7F5EF | #121110 | The page |
| `bg-2` | #F0EEE7 | #0C0B0A | Sidebar, table header, wells |
| `surface-raised` | #FDFCF9 | #1B1A18 | Cards, fields, sheets, menus |
| `ink` | #14181F | #EDEAE3 | Primary text and the primary button |
| `ink-2` | #474E59 | #B5B0A6 | Secondary text |
| `ink-3` | #5E646E | #9C978E | Captions, placeholders |
| `rule` | #DCD8CE | #2F2D29 | Hairlines; never the only cue |
| `rule-strong` | #808388 | #7A766E | Edges of controls, 3:1 or more |
| `crimson` | #9B1B30 | #F2707F | Errors, overdue, red flags, destructive actions |

**Heat.** Saturated colour is kept for the score. A band always shows four things together:
its number, its word, its glyph and its line weight. Colour is never the only signal.

| Band | Score | Glyph | Line weight | Paper line / text | Coal line / text |
|---|---|---|---|---|---|
| Cold | 0 to 39 | Open square | 1.5 px | #6F869E / #435A73 | #61778F / #8BA0B6 |
| Mild | 40 to 59 | Half disc | 2 px | #6F7B55 / #515D36 | #7C8861 / #99A67D |
| Warm | 60 to 79 | Disc | 3 px | #916000 / #7B4F00 | #C2872C / #D99E46 |
| Hot | 80 to 100 | Flame | 4 px | #A73500 / #9B3100 | #FF7F43 / #FE9466 |

Rules:

1. The primary action is ink, not ember. Ember in the product always means "hot". The brand
   ember `#E2540A` appears only in the symbol, app icon and splash.
2. Crimson is never used for heat, and heat is never used for an error.
3. `line` colours are for lines and glyphs only; words and numerals use `text` colours.
4. A document sheet stays Paper in both themes, because the client receives paper.
5. A workspace's own brand colour appears only on its documents, never in the app.

`contrast.js` checks every listed pair. The lowest results are 4.51:1 for text and 3.01:1
for lines and control edges, against targets of 4.5 and 3. `cvd.js` simulates colour
blindness; in greyscale the bands cannot be told apart by colour, which is why the glyph,
word and weight are required.

## 4. Type

Two families, both under the SIL Open Font License and bundled with the app.

- **Fraunces** (`SOFT 100`, `WONK 0`): titles, document titles and large single numerals. It
  has no tabular figures, so it is never used in a column.
- **Schibsted Grotesk**: everything else, and every column of numbers or money.

| Role | Size / line | Weight | Use |
|---|---|---|---|
| `display` | 44 / 48 | 400 | Splash, one hero line |
| `title-lg` | 32 / 40 | 400 | Desktop page title |
| `title` | 26 / 32 | 400 | Phone page title, lead title |
| `title-sm` | 20 / 28 | 450 | Card, dialog and empty-state titles |
| `heading`, `heading-sm` | 17 / 24, 15 / 20 | 600 | Sections, row titles |
| `body-lg`, `body`, `body-sm` | 16 / 24, 14 / 20, 13 / 20 | 400 | Reading, interface, meta lines |
| `label`, `label-sm` | 14 / 20, 13 / 16 | 600 | Buttons, tabs, chips |
| `caption`, `overline` | 12 / 16 | 500, 600 | Helper text, small capitals |
| `numeral-hero`, `-lg`, `-md`, `-sm` | 96, 44, 28, 22 | 400 to 450 | Scores, balance due |
| `numeral-table` | 14 / 20 | 500 | Every column of numbers |
| `doc-title`, `doc-body` | 36 / 40, 15 / 24 | 400 | Document sheets |

No text is smaller than 12. Tabular figures are applied to digits only, not to the commas and
points between them. Money is written with its currency as the regional format says, with
both decimals on documents.

**Large text.** Every role scales with the system setting up to 200%. When the screen is
narrower than about 20 em, a lead row becomes one column with the score first, and a long
button label wraps to two lines. The five labels of the phone bar stay at 12 so that they
fit; a long press shows the large label, and the screen reader always reads the full name.

## 5. Space, shape, depth

- **Spacing:** 4 px base: 2, 4, 6, 8, 10, 12, 16, 20, 24, 32, 40, 48, 64, 80, 96.
- **Radius:** 3 stamps and document sheets; 6 tags and small controls; 10 buttons and fields;
  14 cards and dialogs; 22 floating bars and sheets; full for avatars and switches.
- **Strokes:** 1 hairline and control edge, 1.5 icons and the heavy header rule, 2 focus
  ring, 3 selection bar and progress, 4 score ledger.
- **Depth:** one soft shadow, for raised cards and floating bars. No other shadows.
- **Glass:** only the phone bar, the command palette and floating toolbars. It turns opaque
  when the system asks for reduced transparency or higher contrast, and on slow devices.
  Never behind reading text.

## 6. Layout

| Width | Navigation | Panes |
|---|---|---|
| Under 600 | Floating bottom bar (Today, Leads, Pipeline, Money, More) and a separate capture button | One; detail is a new page |
| 600 to 839 | Rail with labels | One |
| 840 to 1199 | Rail with labels | List and detail |
| 1200 to 1599 | Sidebar | List and detail |
| 1600 and over | Sidebar | List, detail, and the assistant or activity |

- These are different layouts, not one layout stretched. A lead is a card-like row on a
  phone and a table row on a desktop, in "Compact" or "Comfortable" density.
- Reading text is never wider than 680.
- What the navigation holds is set by SHELL-01 to SHELL-03 (module 6, section 3.8). The board
  differs in two ways and the requirements win: the place is named "Automations", not
  "Autopilot", and the sidebar has no saved searches and no pipeline counts (decision 52).
- A floating bar never hides the focused item: lists scroll far enough to clear it.

## 7. Components

All components, in every state and both themes, are on `components-light.png` and
`components-dark.png` (made by `node shoot.js`). The Flutter gallery screen of Phase 1 must
show the same set. In short:

| Group | Parts |
|---|---|
| Actions | Primary, secondary, ghost and destructive buttons; icon button; segmented control; menu |
| Input | Field, text area, select, search, checkbox, radio, switch, chip, band filter |
| Leads | Lead row, lead table, score (three sizes), score scale, stage stepper, "why" ledger, reason tag, red flag |
| Status | Stamp, stage tag, overdue flag, document seal, "Written by AI" and "From your template" marks |
| Automatic work | Level switch, pause, approval card, scheduled card with Stop, "Done for you" row, safeguards |
| Documents | Sheet, totals, paid line, history, pay row, phase track, signature pad |
| Assistant | Messages, record reference, proposed action with Confirm and Cancel |
| Feedback | Snackbar with Undo, banner, tooltip, dialog, sheet, skeleton, empty state, error state, offline mark |

**States.** Every control has default, hover, focus, pressed, disabled and loading; every
input also has error; every list also has loading, empty, error and offline.

Behaviour rules:

1. One primary action per view. In a row it is at the end. On a phone it is full width, with
   the others under it in the order Save, Snooze, Not a fit.
2. **AI text is always marked** "Written by AI", shows which facts it used ("Grounded in"),
   and says that nothing is sent until it is approved.
3. **Marketplace leads** never show a Send button. The action is "Copy and open the post",
   with the line "You submit it yourself on the marketplace."
4. The "why" ledger shows the six parts and the red flags of the scoring model with their
   real points. It adds up to the score. There is no base.
5. Undo is preferred to "Are you sure?". A dialog is used only for what cannot be undone.
6. A button that is off says why, next to it.

## 8. Icons, brand, illustration

- One icon set, drawn for this product on a 24 grid with a 1.5 stroke
  (`design/reference/icons.svg`). An icon in navigation always has a label.
- Symbol, app icon (light, dark, Android adaptive) and splash are in
  `design/reference/brand/`. "Tapish" is a working name; no trademark search has been done.
- Four empty-state drawings are in `design/reference/illustrations/`. An empty state says
  what will appear, and gives one button that makes it happen.

## 9. Motion

The app uses springs; the board's durations are stand-ins.

| Use | Spring (damping, stiffness) | Board value |
|---|---|---|
| Colour, opacity | 1.0, 3800 | 140 ms |
| Selection, switch, menu | 0.9, 1400 | 220 ms |
| Sheet, dialog, page, shared element | 0.9, 700 | 360 ms |
| A stamp pressing in | 0.6, 800 | 280 ms |

- A lead's score moves with it from list to detail (shared element). A score line draws once,
  when the score first arrives, and not on every scroll.
- Haptics: a light tick when a card snaps into a stage, a firmer one when a stamp lands.
  Never on ordinary taps.
- **Reduced motion:** movement becomes a cut or a short fade. Time-left lines still update.
- Target: 60 frames a second or more, measured in Phase 7.

## 10. Words

Plain English, sentence case, short sentences. Say what happened and what to do next. Say
"you" and "your client". No exclamation marks, no blame, no hype. Buttons are verbs. Errors
name the cause and the way out: "The connection timed out at 09:30. The leads you have are
safe. Try again." The product is English only; dates, numbers and money follow the region.

## 11. Accessibility

- WCAG 2.2 AA. Text 4.5:1; large text, icons and control edges 3:1.
- Touch targets are 48 x 48 at widths up to 768. Pointer targets are at least 24 x 24.
- Focus is a 2 px ring with a 2 px gap, visible on every control. Focus order follows
  reading order. Everything works with a keyboard; dragging a card also has "Move".
- A score is read as one phrase: "Score 91 of 100, hot".
- Single-letter shortcuts work only while a list has focus and can be switched off.
- Time limits: the cancel window can be lengthened, and "Pause" holds every scheduled send.

## 12. Checked, and not checked

Checked on the board, by script (`shoot.js`, `contrast.js`, `cvd.js`) and by looking at the
main screens: 22 frames at 320, 390, 768, 1440 and 1920 wide and one screen at 200% text; no
text outside its frame, no text under 12, fonts load, target sizes, colour contrast.

Not checked yet:

- **No independent second review.** Two reviewers criticised the board and their findings
  were worked through, but the planned final review by a fresh reader did not run. The last
  fixes were checked by the person who made them.
- Text cut off inside a scrolling area is only partly covered by the script. One such fault
  was found by eye.
- 1024 has no frame. Only lead lists were drawn at 200%, and only in Paper.
- The board draws about a dozen screens. The other screens in `docs/prd/` are built from the
  same components and reviewed as they are made.
- Real devices, screen readers, focus order, motion and frame rate.

## 13. For the Flutter build

- Tokens become theme extensions: `--color-surface-raised` is `TapishColors.surfaceRaised`,
  `--heat-hot-line` is `TapishHeat.hot.line`, `--type-title-size` is
  `TapishType.title.fontSize`. A screen never contains a raw colour, size or duration.
- Phase 1 adds a test that compares the Dart tokens with `tokens.css`, runs the contrast
  pairs on the Dart values, and takes golden images of the gallery in both themes.
- Apply `FontFeature.tabularFigures()` to digits only. Set Fraunces axes with
  `FontVariation`.
- Every screen is screenshotted at phone and desktop size in both themes, criticised and
  fixed before it counts as done.
