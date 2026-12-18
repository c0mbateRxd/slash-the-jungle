# Round 21 Review — Zoom-Out (Skeptical Architect)

## GrassChopper-Edge Guardrails (`00-master.md`)
All 8 hold across `00`–`13`, `tools/economy.json`, `sim-v10-results.txt`, and `design_draft.md`; **0 Blockers**. Spore 0 loses 100% of the unbanked bag (Keep Loot 29 R$ is the only recovery, free only before `FirstBankDone`); `ColumnCoins` and `SporeDrain` both rise with depth; Recall is a 2.5 s still hold or 25% below 30% Spore; cutting is central (hit-stop, combo pitch, width +1 every 5 Blade levels); hazards start at 40 m; bosses gate zones; Dojo offline is 0.24× active at 60 min/day (0.50× at 10/20 min) and capped at half the last bank; loops run 25 s–3 min, first bank inside minute 1. `econ_sim.py --test` passes and `30 10` matches `sim-v10-results.txt` (17.0 / 105.5 / 366.0 min; odds at luck 10 = 49.61 / 13.33 / 33.32 / 3.67 / 0.067%). `docs/designs/slash-the-jungle-v1.md` equals `design_draft.md` byte-for-byte.

---

## Findings

### 1. [Major] The 60 s in-experience purchase rule is not respected by the offer rules (`06-ux-hud-offers.md` §Offers rule 6; `design_draft.md` #23/#24)
- **What is wrong:** `06` line 94 says *"Purchases cannot complete in the first 60 s in-experience (Roblox), which the rules above already respect."* Only the Starter Pack waits 60 s. After a first bank that can happen at ~5 s (walk 3 m out, cut, walk back), Spore hits 0 at ~30 s and the Keep Loot 29 R$ card is live; the 2× Coins card (3 short banks in a row), the Summon screen's Crystal strip and the Shop all unlock at the first bank, well under 60 s. Those prompts fail for a new player (research `complaints-offers-2026-12.md` line 27; `design_draft.md` line 134 lists the rule as compliance).
- **Fix:** gate every Robux prompt (Keep Loot, 2× Coins, Starter, Crystal strip, Shop, Summon Crystals) on `offers.min_join_s` (60 s) of session time: `Hud` counts from `InitState` (or `InitState` carries `joinUtc`) and shows the button disabled with "Available in Ns". Rewrite `06` rule 6 and add this to `design_draft.md` #23/#24.

### 2. [Major] `StarterPack.bought` is never written and receipts have no once-per-account guard (`05` line 30, `06` lines 87/93, `09` lines 109/115, `design_draft.md` #17)
- **What is wrong:** `05` sells the Starter Pack "once"; `06` gates the offer and the Shop banner on `not bought`; `09` stores `StarterPack {shownUtc, bought}`. No rule sets `bought` and the Receipts step-by-step grants `starter` without checking or writing it. After a purchase the Shop banner keeps showing for the rest of the 24 h, tapping it prompts again, and a second distinct PurchaseId re-grants Kaida + 500 Crystals (the builder has to guess whether to refuse).
- **Fix:** in `09` §Receipts step (2) and `design_draft.md` #17: on a `starter` grant set `StarterPack.bought = true`; if `bought` is already true, record the PurchaseId, skip the grant and return `PurchaseGranted`.

### 3. [Minor] `SELFTEST OK` module list contradicts the `SelfTest` spec (`design_draft.md` line 259 vs #20 line 235, #19 line 231)
- **What is wrong:** the Verification Plan says the console shows `SELFTEST OK` for `Formulas, SummonOdds, Format, OfferRules, DataSchema, Telemetry names`. #20 calls the `selfTest()` of only those five modules (`SelfTest` never requires `Bootstrap`); #19 `Telemetry` defines runtime asserts only, with no `selfTest()`.
- **Fix:** either add `Telemetry.selfTest()` (asserts the 16 event names and allowed field values; no Roblox service calls at require) to #19 and to #20's list, or remove "Telemetry names" from line 259.

### 4. [Minor] Dead/unexplained `LeadHeroShiny` attribute (`09` lines 123 and 133 vs `03` line 43, `11` line 193)
- **What is wrong:** `09` line 133 sets public attributes `LeadHeroId`, `LeadHeroShiny`, `Rebirths`, `IsVip`. `11` line 193 now lists only the three; `09` line 123 disables particles on proxies; `03` line 43 defines Shiny by its sparkle trail. Nothing reads `LeadHeroShiny`, and a builder must invent a non-particle Shiny look for proxies.
- **Fix:** delete `LeadHeroShiny` from `09` line 133 (keeping the three attributes `11` lists), or specify a non-particle tint for Shiny proxies.

### 5. [Minor] `grantServerLuck` still filed under `[M5]` in the build plan (`design_draft.md` #18 vs `09` line 133, `05` line 33)
- **What is wrong:** #18's header is `[M5]` and lists `grantServerLuck(seconds)` / `paidLuckUntil` / `megaPodLuckUntil` under the full version, yet the 199 R$ Server Luck ships in M4. `09` line 133 now says the M1 stub owns the two timers (+1.0 product, +0.25 Mega-Pod, +1.25 at most), so the GDD is right but #18 still reads as an M5 no-op stub.
- **Fix:** in #18 mark `paidLuckUntil`, `megaPodLuckUntil` and `grantServerLuck` as "M1 stub, live in M4 (not deferred to M5)".
