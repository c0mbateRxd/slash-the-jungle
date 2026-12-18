# Round 19 Review — Codebase Details

## Findings

1. **[Blocker] `SetSquad` missing uniqueness check (multi-equip exploit)**
   - **Where:** `docs/gdd/09-tech-architecture.md` (Networking, `SetSquad`), `design_draft.md` (#15 `Economy.luau`).
   - **Issue:** `SetSquad` only validates that `uids` are owned and `#uids <= squadSize` (3, or 4 with `+1 Squad Slot`). It never rejects duplicate `uid`s. A client sending `{secretUid, secretUid, secretUid}` passes validation and stacks the same hero's `HeroBonus` 3–4×.
   - **Fix:** In `09` (`SetSquad`) and `design_draft.md` #15, require all `uid`s in `{uids}` to be distinct (reject if a `uid` appears more than once).

2. **[Major] `dash` grace contradiction (`0.5 s` vs `2 s`)**
   - **Where:** `docs/gdd/02-combat-math.md` (Server checks), `tools/economy.json` (`dash_grace_s: 0.5`), `design_draft.md` (#14 `Combat.luau`).
   - **Issue:** `02` and `economy.json` define a `0.5 s` grace (`dash_grace_s = 0.5`) after an Ultimate dash, whereas `design_draft.md` #14 says "dash clamped at the boss wall with a arrival grace (≤ 2 s)", conflating `dash_grace_s` (0.5 s) with `teleport_grace_max_s` (2 s).
   - **Fix:** Update `design_draft.md` #14 to specify `dash_grace_s` (`0.5 s`) instead of `≤ 2 s`.

3. **[Major] `BestDepth` / `runMaxX` contradiction on ranged Ultimates**
   - **Where:** `docs/gdd/04-economy-progression.md` (Rebirth), `docs/gdd/02-combat-math.md` (Bosses), `design_draft.md` (#13 `Lane.luau`).
   - **Issue:** `04` defines `BestDepth` as `floor(serverX)`, updated live. `02` says `dash` kills go through `killColumn` (`coins, regrowth, BestDepth, runMaxX`). If `killColumn` updates `BestDepth` and `runMaxX` to the killed column's index `j`, a player at `serverX = 80 m` firing a `projectile` Ultimate (range `20 m`) to column `100` gets `BestDepth = 100` (raising Dojo income) without ever reaching `100 m`.
   - **Fix:** In `02` and `design_draft.md` #13, update `BestDepth` and `runMaxX` only from `floor(serverX)` (which `dash` moves directly), never from `killColumn` column indices.

4. **[Major] `Bootstrap` FTUE Epic reveal omits `FirstBankDone` guard**
   - **Where:** `docs/gdd/09-tech-architecture.md` (`InitState`), `design_draft.md` (#20 `Bootstrap.server.luau`).
   - **Issue:** `09` gates the join-time FTUE Epic `SummonResult` on `FtueEpicGranted and not FtueEpicRevealed and FirstBankDone`. `design_draft.md` #20 omits `and FirstBankDone`, which would play the reveal at join before the first bank if a player disconnects between 45 s and banking (contradicting `04`).
   - **Fix:** Add `and FirstBankDone` to the condition in `design_draft.md` #20.

5. **[Minor] Rebirth 2 `hub_banner` multi-player overlap unspecified**
   - **Where:** `docs/gdd/04-economy-progression.md` (Rebirth), `design_draft.md` (#22 `Fx.luau`).
   - **Issue:** `04` places the Rebirth 2 `hub_banner` `BillboardGui` at `x = −8 m`, while up to 12 players share the hub (`server.max_players = 12`). Neither `04` nor `design_draft.md` states whether the banner is local-player-only or spaced along Z, leaving a builder to guess.
   - **Fix:** Specify in `04` and `design_draft.md` #22 that `hub_banner` is client-local at `x = −8 m` (showing the local player's name and Rebirths).

6. **[Minor] `PlayerData.pushState` omits `outOfSpore` one-shot key in `design_draft.md`**
   - **Where:** `docs/gdd/09-tech-architecture.md` (`State`), `design_draft.md` (#12 `PlayerData.luau`).
   - **Issue:** `09` marks both `recall` and `outOfSpore` as one-shot keys flushed immediately and never cached, whereas `design_draft.md` #12 only names `one-shot recall at once`.
   - **Fix:** Add `outOfSpore` alongside `recall` as an uncached immediate-flush one-shot key in `design_draft.md` #12.

7. **[Minor] `ReplicatedStorage.Assets` missing-folder guard for `rojo build`**
   - **Where:** `docs/gdd/09-tech-architecture.md` (Performance), `docs/gdd/12-art-style.md` (Heroes), `design_draft.md` (#1, #22).
   - **Issue:** `09` and `12` define fallbacks when `Assets.Boss<zone>` or `Assets.HeroRig` is missing, but `default.project.json` (`design_draft.md` #1) does not map `ReplicatedStorage.Assets`. Indexing `ReplicatedStorage.Assets` directly will error on a fresh `rojo build -o build.rbxlx` place.
   - **Fix:** Specify `ReplicatedStorage:FindFirstChild("Assets")` before child lookups in `design_draft.md` #22 (`LaneView.luau`, `Fx.luau`).

8. **[Minor] `Slam` boss hit check uses `recentMaxX` without checking `x`**
   - **Where:** `docs/gdd/02-combat-math.md` (Server checks), `design_draft.md` (#14 `Combat.luau`).
   - **Issue:** `Slam` checks `x` within `1 m` of `serverX` and applies "the boss rule above" (`recentMaxX ≥ zone × 100 − 3 m`), which can pass even if `x` is `1 m` behind `serverX` (e.g. `serverX = 97 m`, `x = 96 m`, so `[x − 1, x + 1]` ends at `97 m`).
   - **Fix:** Require `x ≥ zone × 100 − 3 m` in addition to `recentMaxX ≥ zone × 100 − 3 m` in `02` and `design_draft.md` #14.
