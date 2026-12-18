# Round 10 Review — Structural & Maintainability (BRAINSTORM)

## 1. Blocker: Load-Order & `InitState` Dependency Inversion
- **Files & Sections:** `docs/gdd/09-tech-architecture.md` (Folder layout, Networking), `design_draft.md` (§12 `PlayerData.luau`, §20 `Bootstrap.server.luau`).
- **What is wrong:** `09` and `design_draft.md` enforce a strict acyclic require order: `Telemetry (1) → PlayerData (2) → LiveOps (3) → Lane (4) → Combat (5) → MegaPod (6) → Summon (7) → Economy (8) → Receipts (9)`, where each module may require only modules above it. However, `PlayerData` (2) is designated the sole owner of `sendInitState(player)`, and `InitState` must include live events and `serverLuckUntil` (from `LiveOps` 3), `spore`, `bag`, `autoDelve`, `inMegaPod`, `offer` (from `Lane` 4), and `Mega-Pod state` (from `MegaPod` 6). A module at position 2 cannot pull state from positions 3, 4, and 6 without breaking the require DAG.
- **Maintainability Requirement / Fix:** Keep `PlayerData` at (2) owning only profile data and `pushState(player, patch)`. Move initial-join orchestration out of `PlayerData.start(player)` into `Bootstrap.server.luau` (or a post-load `onPlayerReady` hook after `Receipts` 9), passing a `sessionSnapshot` table assembled from `LiveOps`, `Lane`, and `MegaPod` into `PlayerData.sendInitState(player, sessionSnapshot)`.

## 2. Major: `Lane.luau` God-Module Coupling (Tech Debt)
- **Files & Sections:** `design_draft.md` (§13 `Lane.luau`, §14 `Combat.luau`), `docs/gdd/09-tech-architecture.md` (Networking).
- **What is wrong:** `Lane.luau` owns 9 distinct domains: (1) movement & `serverX` clamping, (2) vine HP & lazy regrowth, (3) `CutBatch` token bucket & anti-cheat kicks, (4) Spore & Coin bag, (5) boss HP & weak-point clock (leaving `Combat.luau` as a thin validator), (6) hazard scheduling & pods, (7) Recall state, (8) monetization offer triggers (`starterPending`, Deep Lungs 3-run streak), and (9) Mega-Pod flags (`inMegaPod`, `consumeSwingToken`). Over 6+ weekly Saturday updates (darkness, aerial crystals, boss rush), every new mechanic will couple into `Lane`'s state table and `Heartbeat` loop.
- **Maintainability Requirement / Fix:** Split `Lane.luau` into focused modules before M2/M5 while preserving the 1–9 require DAG: keep `Lane.luau` for movement/vines/Spore/bag, move boss HP + weak-point clock into `Combat.luau` (5), and move monetization streak/trigger tracking (`LastLungsOfferUtc`, `StarterPack.shownUtc`) into `Economy.luau` (8) via a `Lane.onOutOfSpore` / `Combat.onBossKill` callback.

## 3. Major: Split Config Ownership Without Cross-File Validation
- **Files & Sections:** `docs/gdd/09-tech-architecture.md` (Folder layout), `design_draft.md` (§2, §5), `tools/economy.json`.
- **What is wrong:** Numeric and non-numeric definitions for the same entities are split across `Economy.json` (409 lines mixing math, anti-cheat `limits`, client `lane_view`, and LiveOps `blood_bloom`/`darkness`/`daily_shop`) and 5 `.luau` files (`Zones`, `Heroes`, `Products`, `Events`, `Sounds`). For example, `zones` math lives in `Economy.json` while `Zones.luau` holds names/colors/assets; `passes` effects live in `Economy.json` while `Products.luau` holds IDs/prices. No self-test verifies key parity between `Economy.json` and the `.luau` configs.
- **Maintainability Requirement / Fix:** Add a `ConfigParity` check in `SelfTest.server.luau` asserting 1:1 key alignment between `Economy.json.zones` and `Zones.luau`, `Economy.json.passes` and `Products.luau.passes`, and `Economy.json.ultimate.overrides` and `Heroes.luau`.

## 4. Major: Stale Rewarded-Video References & Outdated Draft Header
- **Files & Sections:** `docs/gdd/09-tech-architecture.md` (Data: `PendingKeepLootBag`), `design_draft.md` (Header, Open Questions, §13 `Lane.luau`) vs `docs/gdd/11-risks-alternatives.md` (Round 9).
- **What is wrong:** Round 9 removed rewarded-video Keep Loot from V1. However, `09` Data (`PendingKeepLootBag`) and `design_draft.md` §13 (`Lane.luau`) still state `cleared by decline, video, receipt` / `kept until decline, video or receipt`, `design_draft.md` Open Questions still lists Rewarded video as an open item, and `design_draft.md` Header still reads `rounds 3–7 applied; fresh-context review pending`.
- **Fix:** Remove `video` from `PendingKeepLootBag` lifecycle text in `09` and `design_draft.md` §13, move Rewarded video out of `Open Questions` into `Non-Goals`, and update `design_draft.md` status to `rounds 3–9 applied`.

## 5. Major: Malformed `MegaPodAction / MegaPodState` Table Row
- **Files & Sections:** `docs/gdd/09-tech-architecture.md` (Networking, line 83).
- **What is wrong:** The 4-column table (`Remote | Direction | Payload | Limit`) has payload and rules (`lane HP, pod x, carrier, timer (entry: ...)`) stuffed into the `Direction` column, while `Payload` repeats `{cut, carry} / lane HP, carrier, timer`.
- **Fix:** Split `MegaPodAction` (client → server, `{action = "cut" | "carry", index}`, `6/s`) and `MegaPodState` (server → all clients, `{laneHp, podX, carrier, timer}`, `5 Hz`) into two clean rows, and move the entry/drop rules to prose below the table.

## 6. Minor: Duplicate Hazard Key, Missing Streak Field, Telemetry & Load-Order Nits
- **`tools/economy.json` (`hazards`):** `hit_window_s` (0.3) and `thorn_jump_window_s` (0.3) duplicate the same 0.3 s airborne window. Remove `hit_window_s` and reference `thorn_jump_window_s` only.
- **`design_draft.md` (§13 `Lane.luau`):** Omits the ephemeral 3-run out-of-Spore streak/depth-band state required by `06` (`Deep Lungs` offer). Add `lungsStreak = {count, minDepth, maxDepth}` to `Lane.luau`'s state list.
- **`docs/gdd/10-launch-analytics.md` (Telemetry):** `offer_view.trigger` allows `crystals` (though `06` says Crystal packs are always in the Summon strip, not a triggered card), `receipt.product` has no allowed-value list, and `delve_end.reason` uses `death` instead of `out_of_spore`. Align all three before M1 `Telemetry.luau` asserts them.
- **`docs/gdd/09-tech-architecture.md` (Folder layout):** `Data/PlayerData.luau` is missing its `(2)` load-order tag, and `Remotes.luau` is first in `design_draft.md` §20's require list but omitted from `09`'s list. Add `(2)` and list `Remotes` consistently in both.
