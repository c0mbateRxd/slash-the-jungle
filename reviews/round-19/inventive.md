# Round 19 Review — Inventive Catalyst (Mode: BRAINSTORM)

## 1. [Major] Spatial collision: Hanging Thorns vs. Gem Pod #10 and Zone 2 Boss
* **File & Section:** `tools/economy.json` (`hazards`, `pods`), `docs/gdd/02-combat-math.md` (Bosses; Hazards and pods)
* **Contradiction:** Fixed arithmetic progressions for hanging thorns (`109 + 18k`) vs. fixed coordinates for Aerial Gem Pods (`10 + 15k`) and Zone 2 Boss (`200 m`).
* **What is wrong:** `109 + 18×2 = 145 m` collides exactly with Pod #10 (`10 + 15×9 = 145 m`), and `109 + 18×5 = 199 m` sits inside the `1 m` half-width of the Zone 2 Boss at `200 m`. Players jumping to collect Pod #10 or Slam the Zone 2 Boss weak point (`> 5 studs`) are automatically hit by a hanging thorn (`−4 s` Spore).
* **Inventive Resolution Pattern:** **Segmentation / Extraction** — decouple hanging-thorn spacing from pod/boss coordinates.
* **Concrete Fix:** Set `hazards.hanging_start_m = 112` and `hazards.hanging_spacing_m = 20` (thorns at `112, 132, 152, 172, 192 m`). Every thorn clears all Zone 2 pods (`115, 130, 145, 160, 175, 190 m`) by ≥ 2 m and clears the `200 m` boss by 8 m.
* **Secondary Operational Trade-offs:** Zone 2 has 5 hanging thorns instead of 6; `Autopilot` reads the updated `economy.json` keys automatically.
* **Ideal Final Result (IFR):** No static hazard ever overlaps a jump-reward or boss-Slam zone.

## 2. [Major] `LastSessionBanked` reset on join wipes Dojo income after short check-ins
* **File & Section:** `docs/gdd/04-economy-progression.md` (Offline Dojo), `docs/gdd/09-tech-architecture.md` (Data), `design_draft.md` (#15 `Economy.luau`)
* **Contradiction:** Anti-exploitation Dojo cap (`0.5 × LastSessionBanked`, preventing 10-min players from exceeding active income) vs. 3×/day check-in retention (Dojo 8 h cap + 4 h free summon).
* **What is wrong:** `design_draft.md` #15 resets `LastSessionBanked = 0` on join. If a player logs in for a 30-second check-in (claim Dojo, daily login, free summon) without delving, `LastSessionBanked` becomes `0`, zeroing their next 8 h Dojo payout.
* **Inventive Resolution Pattern:** **Beforehand Cushioning** — replace the per-session overwrite with an amortized cap pool.
* **Concrete Fix:** Replace `LastSessionBanked` with `DojoCapBank` (default `0`): each bank adds `0.5 × bankedCoins` to `DojoCapBank`; on join, Dojo pays `min(rawDojo, DojoCapBank)` and subtracts the paid amount from `DojoCapBank`; Rebirth resets `DojoCapBank` to `0`.
* **Secondary Operational Trade-offs:** One extra subtraction on join and reset on Rebirth; unused cap from active play carries across check-ins without allowing unbounded farming.
* **Ideal Final Result (IFR):** Offline cap tracks actual active earnings across sessions, never punishing brief check-ins.

## 3. [Major] Autopilot arrival math assumes `v = 8 m/s` while vine cutting sets `v = 0`
* **File & Section:** `docs/gdd/01-core-loop.md` (Auto-Delve), `design_draft.md` (#21 `Autopilot.luau`)
* **Contradiction:** Keeping `Autopilot` decoupled from combat/DPS state vs. predicting thorn-wave arrival time (`arrival = atUtc + (waveX - x) / (12 + v)`).
* **What is wrong:** When `AutoDelve` is `on` and the player is stopped cutting a vine column (`HP / DPS > 0`), actual `v` is `0`, not `8 m/s`. Using `12 + 8 = 20 m/s` predicts arrival `0.5 s+` too early (`0.75 s` vs `1.25 s` at `15 m`), causing premature jumps that land before the wave arrives.
* **Inventive Resolution Pattern:** **Inversion** — trigger jumps on spatial distance to the wave rather than velocity-dependent time-to-arrival.
* **Concrete Fix:** Compute current wave position `waveX_now = waveX - 12 * max(0, now - atUtc)` and jump when `0 < waveX_now - x <= 4.2 m` (at `v = 0`: `4.2 / 12 = 0.35 s` lead; at `v = 8`: `4.2 / 20 = 0.21 s` lead—both inside the `0.54 s` jump + `0.45 s` server grace window).
* **Secondary Operational Trade-offs:** Slightly tighter `0.21 s` visual lead when sprinting at full `8 m/s`, still well within the `0.54 s` airtime.
* **Ideal Final Result (IFR):** Jump timing is invariant to whether the player is moving or blocked by a vine.

## 4. [Minor] Builder gap: `Deep Lungs` streak during FTUE (`FirstBankDone = false`)
* **File & Section:** `docs/gdd/06-ux-hud-offers.md` (Offers without pop-up spam), `design_draft.md` (#15 `Economy.luau`)
* **What is wrong:** `06` counts the 3-run `Deep Lungs` streak from `Lane.onOutOfSpore` when `bag > 0`, but before `FirstBankDone`, out-of-Spore banks for free without opening Keep Loot (`01`). A builder must decide whether FTUE runs count.
* **Concrete Fix:** Specify that `Economy` ignores `onOutOfSpore` for the `lungs` streak while `FirstBankDone` is `false`.

## 5. [Minor] Contradiction: Hero rig part count (7 vs 8)
* **File & Section:** `docs/gdd/03-heroes-summons.md` (Look) vs `docs/gdd/12-art-style.md` (Direction)
* **What is wrong:** `03` states "7 parts, as in 12", while `12` specifies a 7-Part rig (`HumanoidRootPart`, `Torso`, `Head`, 4 limbs) plus a hair accessory (8 parts).
* **Concrete Fix:** Update `03` to "8 parts (7-part rig + hair)".
