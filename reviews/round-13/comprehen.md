# Round 13 Review — Comprehension Goldfish

## Blockers

### 1. Missing remote for "join card closed" → pending FTUE Epic reveal
- **Where:** `design_draft.md` (Target 20, `Bootstrap`), `06-ux-hud-offers.md` (Offers §1), `09-tech-architecture.md` (`ClientEvent`).
- **Issue:** `Bootstrap` is specified to play a pending FTUE Epic reveal (`FtueEpicGranted and not FtueEpicRevealed`) "after the join card closes," and `06` sequences `PendingKeepLootBag` and `PendingTrait` after it too. However, `09` defines no remote for the client to report that the join card closed (or that the reveal played); `ClientEvent` only accepts `kind = "ftue" | "offer_view"`.
- **Fix:** Add `pendingFtueReveal = (FtueEpicGranted and not FtueEpicRevealed)` to `InitState`, play the reveal locally after the join card closes, and send `ClientEvent {kind = "ftue_reveal", value = 1}` (rate 1/s) so `Economy` sets `FtueEpicRevealed = true`; or add `"join_card_closed"` to `ClientEvent.kind` so the server fires `SummonResult`.

## Major

### 2. `weakStartUtc = 0` formula shows idle boss weak point as open
- **Where:** `09-tech-architecture.md` (Networking, `State`).
- **Issue:** `State` defines `weakStartUtc` as `0 when idle; the client shows the weak point while (GetServerTimeNow() − weakStartUtc) % 8 < 2.5`. When `weakStartUtc == 0`, `GetServerTimeNow() % 8 < 2.5` is `true` 31.25% of the time even when no boss is engaged.
- **Fix:** Change the client check to `weakStartUtc > 0 and (GetServerTimeNow() - weakStartUtc) % 8 < 2.5`, and reset `weakStartUtc = 0` in `Lane` when boss HP resets.

### 3. Phantom "5-min gap" rule referenced for `OfferRules.luau`
- **Where:** `11-risks-alternatives.md` (Round 11), `06-ux-hud-offers.md` (Offers §2–3), `design_draft.md` (Target 8b).
- **Issue:** `11-risks-alternatives.md` states `OfferRules.luau` "rules now name `ctx` and which cards are exempt from the 5-min gap." Neither `06`, `design_draft.md`, nor `economy.json` defines a 5-min gap between offers. A builder cannot tell whether a `300 s` cooldown exists or was removed.
- **Fix:** Either add `offer_gap_s = 300` to `Economy.json` `offers` and `lastOfferUtc` to `ctx` in `06` (listing exemptions like `keep_loot` and `crystals`), or remove "5-min gap" from `11`.

### 4. FTUE step 7/8 race condition and missing `LogOnboardingFunnelStepEvent` names
- **Where:** `06-ux-hud-offers.md` (FTUE), `09-tech-architecture.md` (`ClientEvent`), `10-launch-analytics.md` (Telemetry).
- **Issue:** `06` fires step 8 on "any summon or free summon while `FtueStep` = 7; server-set," while `09` has the client send step 7 via `ClientEvent`. If a player summons right after step 6 before the client's step-7 `ClientEvent` arrives, `FtueStep` is still 6 and step 8 is skipped. Also, `10` uses `LogOnboardingFunnelStepEvent` for `ftue_step` 1–8 without specifying the required `stepName` strings.
- **Fix:** Advance `FtueStep` to 7 on the server when `FirstBankDone` becomes `true` (and trigger step 8 whenever `FtueStep >= 6` and `< 8`), and list the 8 `stepName` strings in `10`.

### 5. Unspecified player rig vs. `standing_root_y_studs = 3`
- **Where:** `09-tech-architecture.md` (Movement), `12-art-style.md` (Heroes), `02-combat-math.md` (Hazards).
- **Issue:** `09` sets `HipHeight` so a standing `HumanoidRootPart` sits at `y = 3` (`standing_root_y_studs`), which the hanging-thorn check (`> 5` studs) relies on. `12` defines a part-built chibi rig for "Heroes" without stating whether the player's character uses a fixed `StarterCharacter` or standard R6/R15 Roblox avatars (whose root height varies by body scale).
- **Fix:** State in `09` and `12` whether the player uses a fixed `StarterCharacter` (with exact `HipHeight` and `HumanoidRootPart` size) or a dynamic `HipHeight` calculation on `CharacterAdded`.

## Minor

### 6. Overlapping `megapodIntervalS` and Daily Shop slot-4 storage cap
- **Where:** `08-liveops-events.md` (Event switching; Daily shop).
- **Issue:** Overlap rules cover `luckAdd`, `yieldMult`, and `shinyMult`, but not `megapodIntervalS` when two active events set it. Also, Daily Shop slot 4 (800 Gems) is blocked only if owned non-shiny at 5 stars; if `#Heroes >= 100` and unowned, buying it converts 800 Gems into 25 overflow Gems.
- **Fix:** Use `math.min` for overlapping `megapodIntervalS`, and grey out/reject slot 4 when `#Heroes >= 100` and the non-shiny Epic is unowned.

### 7. Autopilot hanging-thorn check ignores forward travel during jump
- **Where:** `01-core-loop.md` (Auto-Delve), `design_draft.md` (Target 21).
- **Issue:** `Autopilot` skips jumping "within 1 m of a hanging thorn," but walking at `8 m/s` after jumping `0.35 s` before a wave moves the player `2.8 m` forward into a thorn ahead.
- **Fix:** Check `[serverX - 1, serverX + 4]` against hanging-thorn positions before jumping.

### 8. Missing `Lane.isInMegaPod` getter and glossary terms
- **Where:** `design_draft.md` (Target 13), `00-master.md` (Glossary).
- **Issue:** `Economy.setAutoDelve` must reject while `inMegaPod`, but `design_draft.md` only lists `Lane.getServerX` and `Lane.getLastActiveUtc`. `00-master.md` Glossary omits `Blade Tier` and `Rootgod`.
- **Fix:** Expose `Lane.isInMegaPod(player)` (or enforce `not inMegaPod` inside `Lane.setAutoDelve`) and add `Blade Tier` and `Rootgod` to `00-master.md` Glossary.
