# Rules-mechanism probe (run 2026-11-27 against the Firestore emulator)

`node e2e/rules-probe/probe.mjs` loads `probe.rules` into a throwaway project and checks:

| # | Mechanism | Result |
|---|---|---|
| P1 | Group member lists `expenses where groupId==X` via `get(/groups/$(resource.data.groupId))` | OK; outsider denied |
| P2 | 1 expense + N notifications in ONE batch, each doing `getAfter` on the same expense (N = 9…99) | accepted for every N |
| P3 | Rule needing 12 distinct `get()` calls (production limit: 10 single-doc, 20 batch) | **ALLOWED – the emulator does not enforce the access-call limit** |

Consequence: a green emulator run does not prove production compliance for P2. The app therefore sends fan-out in small batches
(≤ 8 notifications each, one `getAfter` per notification) so that even per-call counting stays under the limit.
Whether production de-duplicates repeated `getAfter` on the same document is NOT verified here.
