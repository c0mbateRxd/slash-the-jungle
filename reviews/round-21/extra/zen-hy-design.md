# Round 21 design review: Slash the Jungle

Lens: EGM design critic, brainstorm mode, applied to system architecture and economics (simulation fidelity, build sequencing, data ownership). Read 00–13, `design_draft.md`, `slash-the-jungle-v1.md`, `economy.json`, `econ_sim.py`, `sim-v10-results.txt`, `LESSONS.md`, `docs/research/`, and `conductor/*.md`. No round 3–20 proposal is re-raised. Line refs are 1-based.

## Findings

**Blocker 1. The simulator cannot lose a bag, so every pacing number is perfect-play.**
`tools/econ_sim.py:56-75` breaks when Spore is low, walks home, and banks `bag` unconditionally at line 74. There is no out-of-Spore branch. Guardrail 1 (`00:47`) and its own test ("a passes-owning bot still loses its bag at Spore 0") cannot be run against this sim. `04:74` lists only speed-ups (jumping, Slam, Ultimates, pods, friend bonus) and concludes real players will be faster than the table. Bag loss pushes the other way, and it is the whole hook. The 24 s / 17.0 min / 105.5 min / 366 min figures and the FTUE funnel (`10:11-12`) are a lower bound on time to milestone. Fix: add `bag_loss_rate` to `delve()` (start 0.10, tune from telemetry), or label the table at `04:37-52` "no bag loss" and make the soft-launch gate include the `delve_end.reason = out_of_spore` share. Without one of these, D1 ≥ 12% has no loss-adjusted baseline.

**Blocker 2. M5 is both before launch and after the gate.**
`00:38` (locked 8) and `08:36` say weeks 1–2 code is built before launch in M5. `00:112,116` say M5 is built after the D1 gate and that the same features (Blood Bloom, darkness, daily shop, the LiveOps reader) ship after the gate. `design_draft.md:12,225` treats M5 as part of V1's five milestones and builds the full modules there. `04:56` requires zone 3 by day 7, and zone 3's darkness visual is an M5 code item (`08:20`). A planner cannot tell whether week-1 content exists on day 7. Fix: one sentence in `00` separating build from enable. M5 is built before launch with flags off; the gate releases growth spend and flips flags, not code availability. Zone 3 rows plus darkness then ship on the first Saturday whatever the gate does.

**Major 3. Blade Tier 3 is labelled ×7 in 01 but is ×49.**
`01:33` says the zone 2 boss gives "Blade Tier 3 (×7)" and `01:32` says Tier 2 is "×7 damage". `02:10` and `12:22` say TierMult is a product (1, 7, 49), and `01:36` says the ×7 step is what cut zone 2 from 209 to 105.5 min. A builder following the table implements ×7 after zone 2 and halves late-game damage, restoring the grind the tier was added to fix. Fix: `01:33` becomes "Blade Tier 3 (×49 total, a further ×7 step)".

**Major 4. Rebirth can strand an in-flight 29 R$ Keep Loot receipt.**
`04:29` says Rebirth resets both `PendingKeepLootBag` and `LastKeepLootBag`. `09:115` and `design_draft.md:223` say a late receipt still pays `LastKeepLootBag` after a decline. A player who completes the 29 R$ prompt and reaches the hub before the 15 s wait can Rebirth, clear both bags, and pay for nothing. This breaks G6 (`design_draft.md:31`). Fix: `Economy.rebirth` leaves the two bags alone while a Keep Loot receipt is pending, or the receipt snapshots the amount and grants from that snapshot regardless of Rebirth.

**Major 5. No module owns UltimateCharge.**
`02:43` says each cut charges 1%, including Slam cuts; `09:71` says the server counts cuts; the schema has `UltimateCharge` (`09:106`); `design_draft.md:207` (Lane) and `:211` (Combat) never say who writes it. Fix: one line in the draft. `Lane.onCutBatch` increments per accepted column cut, `Combat.slam` per accepted Slam cut, both through `PlayerData.pushState`.

**Minor 6.** `02:77` says V1 tops out around 1e18, but `round3(1.9e11 × 7^8) ≈ 1.1e18` and `01:60` lets the lane run past zone 2 without end. Doubles still hold it, so nothing breaks. Restate the bound as "costs pass 1e18 after Rebirth 7; BigNum stays unnecessary below 1e300."

**Minor 7. Casual offline income hits the 0.5 cap exactly.**
`sim-v10-results.txt:35,39` report median 0.50 at 20 and 10 min/day because `dojo_cap_last_session` 0.5 binds. Guardrail 7's test is met, but `00:53` promises about 0.24× generally. Either document 0.5 as the casual case or lower the cap to 0.35 and rerun 10/20/60.

## Contradictions and remaining decisions

Contradictions are findings 2, 3 and 4. Other numbers check out against `economy.json`: odds at luck 10 (49.6/13.3/33.3/3.67/0.067%), regrow 0.25 × 2 = 0.5 coins, tier product 7 then 49, boss Gems 150/25, 5 boss scrolls, the 45 s Epic, the 2^53 crossing at Rebirth 6, and 0.24 offline at 60 min. All 8 edge guardrails hold as written. Finding 1 is a sim gap, not a design break.

A builder still has to decide who writes UltimateCharge (5), whether the autopilot turns on its own 80%-of-best-depth target (`01:44`) or only on `State.autoDelve = retreat` (`design_draft.md:239`), and whether `showAnnounce` off also removes the screen flash (`06:72`, `03:59`).
