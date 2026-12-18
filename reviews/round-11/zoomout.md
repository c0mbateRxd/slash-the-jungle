# Zoom-Out Review — Round 11 (BRAINSTORM)

## Blockers

1. **`SelfTest` fails on `Economy.json` key-equality checks** (`design_draft.md` §Target Files #20; `tools/economy.json` `passes`, `ultimate.overrides`; `05-monetization.md` §Game passes)
   - `design_draft.md` #20 specifies that `SelfTest.server.luau` asserts `Economy.json` `passes` and `ultimate.overrides` have the *same keys* as `Products.luau` and `Heroes.luau`.
   - In `tools/economy.json`, `passes` has 5 keys (`vip`, `coins2x`, `lucky`, `extra_slot`, `deep_lungs`) while `Products.luau` has 6 (adds `skip_anim`). Likewise, `ultimate.overrides` has 1 key (`rootking_eon`) while `Heroes.luau` has 8.
   - **Fix:** Add `"skip_anim": {}` to `economy.json` `passes`, and change `SelfTest` to assert `ultimate.overrides` keys are a *subset* of `Heroes.luau` keys.

## Majors

2. **`OfferRules.luau` is dead abstraction and contradicts `06`** (`design_draft.md` #8b; `06-ux-hud-offers.md` §Offers without pop-up spam; `tools/economy.json` `offers.min_gap_s`)
   - `design_draft.md` #8b says `OfferRules.canShow` enforces one card per 5 min (`min_gap_s = 300`) outside the shop "except the out-of-Spore screen". `06-ux-hud-offers.md` also exempts `Starter Pack` and `Deep Lungs` (both server-driven) and `crystals` (always in Shop).
   - Because 4 of the 5 offer triggers bypass `min_gap_s`, only `coins2x` (already capped at once per session) is subject to it—meaning the 300 s cooldown can never fire. Keeping a dedicated shared module for one session boolean violates YAGNI.
   - **Fix:** Remove `OfferRules.luau` and `offers.min_gap_s` (300); inline `not inLane and not coins2xShown` in `Hud.luau`. (If `OfferRules.luau` is kept for server self-tests, update `design_draft.md` #8b to exempt `starter` and `lungs` so it matches `06`.)

3. **Mega-Pod carrier drop, reward threshold, and portal gaps** (`09-tech-architecture.md` §Networking; `design_draft.md` #18; `01-core-loop.md` §Server event: Mega-Pod)
   - Dropping the pod mid-lane (idle 3 s or < 2 m progress in 5 s) does not reset `WalkSpeed` from `22.4` back to `32` (`design_draft.md` #18 only resets it in `exitMegaPod`), leaving the player slowed until exit.
   - **Fix:** Reset `WalkSpeed = 32` whenever `MegaPod` drops the pod.
   - **Builder decisions left open:**
     - `01` requires "carried for 5 s" for rewards; specify cumulative `carrySeconds >= 5` across drops (not single-carry).
     - `MegaPodAction {action = "cut" | "carry", index}` leaves `index` undefined for `"carry"`; specify `index` optional/ignored for `"carry"`.
     - Hub portal entry (`x = -10 m`) lacks an active-event guard and touch debounce; require `isActive and serverX <= 0` with a 0.5 s per-player debounce.

## Minors & Contradictions

4. **`offer_buy` and `receipt` telemetry missing from `Receipts.luau`** (`10-launch-analytics.md` §Telemetry; `design_draft.md` #15, #17)
   - `10` logs `offer_buy` when a product/pass is bought within 120 s of `offer_view`, and `design_draft.md` #15 puts the 120 s window in `Economy.luau`, but #17 (`Receipts.luau`) never mentions logging `receipt` or `offer_buy`, nor mapping `deep_lungs` → `lungs` and `crystals_*` → `crystals`.
   - **Fix:** Have `Receipts.luau` log `receipt` and call `Economy.recordOfferBuy(player, key)` (on both `ProcessReceipt` and `PromptGamePassPurchaseFinished`) using an explicit `{deep_lungs = "lungs", starter = "starter", coins2x = "coins2x", keep_loot = "keep_loot", crystals_* = "crystals"}` map.

5. **`Blood Bloom` vs scheduled `shinyMult` contradiction** (`08-liveops-events.md` §Specs vs `design_draft.md` #18)
   - `08` specifies `max(shinyMult)` when Blood Bloom (`shinyMult = 3`) overlaps a scheduled event; `design_draft.md` #18 says multiply `shinyMult` across overlapping events.
   - **Fix:** Update `design_draft.md` #18 to multiply `shinyMult` across scheduled events first, then take `math.max` with Blood Bloom's `3`.

6. **Creator Dashboard error reporting is unverified** (`10-launch-analytics.md` §Telemetry)
   - `10` notes it is `UNVERIFIED` whether `warn()` lines appear in Creator Dashboard error reports.
   - **Builder decision:** Verify in M1; if `warn()` is excluded, report server/receipt failures via `task.spawn(error, msg)` instead of `warn()`.

## Numbers & Simulator Verification

Checked `01`–`05` against `tools/economy.json`, `tools/econ_sim.py`, and `docs/research/sim-v7-results.txt`: all upgrade formulas (`90×1.226^L`, `200×1.276^L`, `500×1.35^L`), damage/coin/Spore/Dojo math, and sim v7 medians (first upgrade 22 s, zone 1 boss 13.5 m, zone 2 boss 76.8 m, Rebirth 1 90.8 m, Rebirth 5 326.8 m, offline share 0.24, pass deltas −34% / −8% / −33% / −12% / −49%) match.
