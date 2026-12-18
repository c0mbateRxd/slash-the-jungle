# Round 11 Review — Comprehension (Mode: BRAINSTORM)

Reviewed `docs/gdd/00-master.md`–`13-toolchain.md`, `design_draft.md`, `tools/economy.json`, `tools/econ_sim.py`, `docs/research/sim-v7-results.txt`, and `docs/LESSONS.md`. All pacing and pass numbers in `00`, `04`, and `design_draft.md` match `economy.json` and `sim-v7-results.txt`.

## Findings

### 1. Major — `Hazard` remote payload is undefined
- **Location:** `09-tech-architecture.md` (Networking), `01-core-loop.md` (Auto-Delve), `02-combat-math.md` (Hazards).
- **Issue:** `Hazard` sends `{kind, x, atUtc}`, and `Autopilot` predicts wave arrival from `x` and `atUtc`. None of the three fields are defined: a builder must guess whether `x` is `serverX` or the spawn coordinate (`serverX + 15 m`), whether `atUtc` is the warning-sent time or the spawn time (`now + 0.8 s`), and what string `kind` holds.
- **Fix:** Define `Hazard` as `{kind = "thorn_wave", x = spawnX_m, atUtc = spawnUtc}` where `spawnX_m = serverX + 15` and `spawnUtc = now + 0.8`. State that `Autopilot` computes arrival from `x` and `atUtc` using wave speed `12 m/s` (closing speed `20 m/s` while moving right at `8 m/s`).

### 2. Major — Missing saved flag for post-first-bank FTUE Epic reveal
- **Location:** `04-economy-progression.md` (Currencies), `09-tech-architecture.md` (Data).
- **Issue:** `04` states that if a player banks before 45 s (`FirstBankDone = true`), the FTUE Epic's full reveal plays "at the next hub return or join." `DataSchema` (`09`) has `FtueEpicGranted` and `FirstBankDone`, but no flag tracking whether the reveal played. If the player disconnects in the lane after 45 s, a rejoin cannot tell whether to play the reveal.
- **Fix:** Add `FtueEpicRevealed [false]` to `Progress` in `09` DataSchema. Set it `true` when `SummonResult` fires for the FTUE Epic (at first bank, or on next hub return / join if `FtueEpicGranted and not FtueEpicRevealed`).

### 3. Major — Contradictory `shinyMult` stacking rule
- **Location:** `08-liveops-events.md` (Event switching vs Blood Bloom), `design_draft.md` (Item 18).
- **Issue:** `08` (Event switching) and `design_draft.md` state that overlapping events *multiply* `shinyMult`, whereas `08` (Blood Bloom) states that when hourly Blood Bloom and a scheduled `params.shinyMult` event both apply, the *larger* `shinyMult` is used, never the product. A builder must decide how multiple scheduled events combine with Blood Bloom.
- **Fix:** Define one formula in `08` and `design_draft.md`: `shinyMult = max(bloodBloomMult, productOfScheduledEvents)` (or `max` across all active sources), where `bloodBloomMult` is `3` during the first 5 min of each UTC hour when `blood_bloom` is enabled.

### 4. Major — Dash Ultimate omits rarity multiplier and stopping coordinate
- **Location:** `02-combat-math.md` (Ultimates).
- **Issue:** Line 43 defines Ultimate damage as `template multiplier × rarity multiplier × SwingDamage`, but the `dash` row (line 49) says "dealing 3× to each column" and "the dash's 3× × cut width once", omitting the rarity multiplier (`1.5×` Ryo, `5×` Rootking Eon). Also, when a dash stops at the first surviving column `i` (`[i − 1, i]`), the resulting `serverX` (`i − 1` vs `i`) is unstated.
- **Fix:** Write `3 × rarity multiplier × SwingDamage` (`4.5×` Ryo, `15×` Rootking Eon) in the dash row, and specify `serverX` stops at `i − 1` m (front edge of the surviving column).

### 5. Minor — Field Ultimate wording reads as double-multiplying
- **Location:** `02-combat-math.md` (Ultimates, lines 8 and 50).
- **Issue:** Line 8 puts `Field (1 + rarity multiplier)` inside `SwingDamage`, while line 50 describes `field` as `5 s of SwingDamage × (1 + rarity multiplier)`, which reads as applying the multiplier twice.
- **Fix:** Reword line 50 to: `5 s where SwingDamage gains the Field factor (1 + rarity multiplier): Rare 2×, Epic 2.5×, Legendary 3×, Mythic 4×, Secret 6×`.

### 6. Minor — `Recall` hub check and `State` key omission
- **Location:** `09-tech-architecture.md` (Networking, lines 67 and 87).
- **Issue:** `Recall` lists `State` sending `recall = "cancelled"`, but `recall` is omitted from the `State`/`InitState` key list, and `09` does not state that `Recall` is rejected when `serverX <= 0`.
- **Fix:** Add `serverX > 0 and not inMegaPod` to `Recall`'s server validation, and list `recall = "cancelled"` under `State`.

### 7. Minor — `offer_buy` attribution missing from `Receipts.luau` plan
- **Location:** `design_draft.md` (Item 17), `10-launch-analytics.md` (Telemetry).
- **Issue:** `10` logs `offer_buy` when a product or pass (`lungs`, `coins2x`) is bought within 120 s of `offer_view` (kept in `Economy`). `design_draft.md` §17 omits checking `Economy`'s 120 s window in `ProcessReceipt` and `PromptGamePassPurchaseFinished`.
- **Fix:** Add `log offer_buy if bought within 120 s of Economy's offer_view` to `Receipts.luau` in `design_draft.md`.

### 8. Minor — Ambiguous font names and Daily Shop 5-star check
- **Location:** `06-ux-hud-offers.md` (Visual style), `08-liveops-events.md` (Daily shop).
- **Issue:** `06` names "Fredoka" and "Builder Sans" without Roblox font identifiers. `08` greys out the featured Epic if owned at 5 stars without specifying the normal (`shiny == false`) entry, even though `03` stores normal and shiny copies separately.
- **Fix:** Specify `Enum.Font.FredokaOne` and `Enum.Font.BuilderSans` in `06`, and `shiny == false and stars == 5` for the Daily Shop Epic check in `08`.
