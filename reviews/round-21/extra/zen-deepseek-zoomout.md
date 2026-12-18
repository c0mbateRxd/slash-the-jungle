# Round 21 Review - Zoom-Out (Skeptical Architect, final)

## GrassChopper edge (`00-master.md`)
All 8 guardrails hold (0 blockers): every delve risks the unbanked bag (Keep Loot 29 R$ only recovery; first bank free in FTUE only); `ColumnCoins` rises and `SporeDrain` grows with depth; Recall costs a 2.5 s hold or 25% below 30% Spore; cutting is the core (Auto-Delve pays 50% coins, no Gems, turns off after 2 hazard hits, M5); hazards start at 40 m; living bosses wall each 100 m zone; Dojo is 0.24x active at 60 min/day and <= 0.5x at 10/20 min; loops run 25 s-3 min. No rule, product or feature sells a depth skip, opens a mowing field, or moves progression to pets, AFK zones or clickers. Sim-v10 numbers in `00`, `04`, `05` and `economy.json` match (`sim-v10-results.txt`); `design_draft.md` is byte-identical to `docs/designs/slash-the-jungle-v1.md`. Round-20 findings 1-7 are fixed; only #8 remains below.

## Findings

### 1. [Major] Codes have no soft-launch milestone owner - `conductor/tracks/m4.md` (Scope) vs `00-master.md` (Launch scope), `09` (Soft-launch stubs), `conductor/tracks/m5.md`
- **What is wrong:** `00-master.md` puts "codes from the `Events.luau` defaults table" in M1-M4 soft launch, and `09` says the M1 `LiveOps` stub serves `Events.luau` codes (`SLASH`, 100 Gems), with the More drawer's Codes panel in `06` and the `RedeemCode` remote in `09`. But no track from M1 to M4 mentions Codes or the More drawer; `m5.md` lists "codes" as M5 scope. A builder following the tracks ships V0.9 without code redemption, or has to guess where it belongs.
- **Fix:** Add to `m4.md` Scope: "More drawer with Codes panel; `RedeemCode` reading `Events.luau` defaults (`SLASH` = 100 Gems, one use per account, case-insensitive, rejects invalid/expired/redeemed without error state)"; add a Done-when test that `SLASH` grants once and a replay returns `redeemed`.

### 2. [Minor] Stale VIP payback claim - `05-monetization.md` (Passes table, VIP row)
- **What is wrong:** The row grants "150 Gems a day" but justifies it with "(500 made VIP pay for itself in 2-4 days against Crystal packs)". At 150/day, matching 4 Crystal packs (316 R$ = 1,200 Gems) takes 8 days, not 2-4; at 500/day it was 2.4 days. The value rationale now contradicts the shipped number.
- **Fix:** Replace the parenthetical with "150/day is 1,200 Gems (about 4 Crystal packs) in 8 days, before the +25% playtime Gems and luck", or delete it.

### 3. [Minor] Server-luck cap wording says two things - `03-heroes-summons.md` (Luck, Potions paragraph) vs `09-tech-architecture.md` (Soft-launch stubs)
- **What is wrong:** `03` says the paid +1.0 and Mega-Pod +0.25 add "up to +1.25 together" but also "never stacking above +1.0". A builder could read the second clause as capping the server bucket at +1.0, breaking the +0.25 Mega-Pod stack that `09` explicitly puts at "+1.25 at most".
- **Fix:** Rewrite the clause as: "another product grant extends only the end time by 15 min, at most 60 min remaining; the paid boost is always +1.0, so the server bucket tops out at +1.25 with an active Mega-Pod".

### 4. [Minor] `offer_view.trigger` allowlist miscounted - `09-tech-architecture.md` (Remotes, `ClientEvent`)
- **What is wrong:** `09` says "`offer_view` values are the `offer_view.trigger` list of 10", but `10-launch-analytics.md` defines 5 values (`keep_loot`, `lungs`, `starter`, `coins2x`, `crystals`). Read literally, 10 values.
- **Fix:** Change to "the 5 `offer_view.trigger` values in GDD 10 (`keep_loot`, `lungs`, `starter`, `coins2x`, `crystals`)".

### 5. [Minor] `delve_end.zone` off by one at 100/200 m - `10-launch-analytics.md` (Events table, `delve_end`)
- **What is wrong:** `zone = zoneAt(max(1, ceil(runMaxX)))` passes a depth in metres to `zoneAt(i)`, which takes a 1-based column index (`depth = i - 1`). At `runMaxX = 100` (zone 1 boss wall) `zoneAt(100)` returns 1 instead of 2; at 200 it returns 2 instead of 3 (clamped to 2 zones).
- **Fix:** `zone = math.clamp(math.floor(runMaxX / 100) + 1, 1, #zones)` (matching `02`'s `floor(d / 100) + 1`).

### 6. [Minor] Pod Gem rounding unspecified - `02-combat-math.md` (Hazards and pods, Aerial Gem pod)
- **What is wrong:** "Gems = 5 + 1 per 20 m of depth, max 15" leaves floor/ceil/round to the builder: a pod at 10 m gives 5 or 6.
- **Fix:** State `min(15, 5 + floor(x / 20))` with `x` = the pod's position (so the first 6-Gem pod is at 30 m).

### 7. [Minor] Darkness cut-out has no asset slot or screen centre - `08-liveops-events.md` (Darkness) and `design_draft.md` #23
- **What is wrong:** Round-20 #8 is still open: `08` specifies a radial cut-out, and `design_draft.md` #23 only says "(one ImageLabel beyond 200 m)". No mask asset is named, and the camera leads the player by 6 studs, so the hole is not at screen centre.
- **Fix:** Add `darknessMaskId` to `Config/Zones.luau` (or `Assets`) and state in #23 that the cut-out is positioned through `Camera:WorldToViewportPoint(rootPart.Position)`.

## Verdict
One major track gap (codes) and six minor word/number fixes; no blocker on money safety, Roblox rules or the edge. After 1-7, nothing else needs changing.
