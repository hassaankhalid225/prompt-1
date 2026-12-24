# Decisions

One line per decision, newest at the bottom. Format: date, decision, reason.

| # | Date | Decision | Reason |
|---|---|---|---|
| 1 | 2026-12-24 | Use Flutter 3.50.4 stable (Dart 3.14.4) | Latest stable in the official release feed on this date |
| 2 | 2026-12-24 | Keep all planning docs under `docs/` with numbered names | Matches the phase order and makes resuming a session simple |
| 3 | 2026-12-24 | Build the freelancer and small-agency client system (idea 1 in `docs/01_IDEAS.md`) | Highest weighted score (3.75 of 5); no alternative was clearly better, which was the bar for replacing it |
| 4 | 2026-12-24 | Position it as a source-agnostic "lead to paid" pipeline, not as an Upwork tool | Upwork's API and MCP terms forbid monetising Upwork-dependent features; the defensible value is the cross-source pipeline, follow-ups and the money side |
| 5 | 2026-12-24 | Never connect to Upwork's API or MCP server, never ship a browser extension, never fetch marketplace URLs from our servers | Those routes fall under terms that bar scoring, monitoring and paid products; user-pasted text and forwarded emails send no requests to the marketplace |
| 6 | 2026-12-24 | Working product name: Tapish (Urdu for "warmth", as in warm leads) | Short, no software product found with the name, `tapish.app` did not resolve in DNS; a formal trademark search is still the owner's step before public launch |
| 7 | 2026-12-24 | Keep raw research output in `docs/research/raw/` | Every claim in the docs can be traced to the page it came from and to the fact-checker's verdict |
| 8 | 2026-12-24 | Cloud sessions use Google's Maven Central mirror through a Gradle init script | Maven Central returned 404/429 at random from this network and broke Android builds |
