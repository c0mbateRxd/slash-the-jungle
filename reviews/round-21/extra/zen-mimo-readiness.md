# Round 21 (final) — Implementation Readiness, BRAINSTORM mode

**Guardrails (00 "The edge"): all 8 hold** across 01–13, `economy.json`, `econ_sim.py`, sim-v10 and `design_draft.md`. 1 bag loss intact (Keep Loot 29 R$ only, free only before `FirstBankDone`); 2 `ColumnCoins` and `SporeDrain` both rise with d; 3 Recall = 2.5 s hold or −25 %, no free teleport sold; 4 first upgrade 24 s visible (+4 % damage numbers per level, 12); 5 hazards from 40 m, hanging thorns 112 m, pods 10 m; 6 no product sets `ZoneCleared`; 7 offline 0.24× median at 60 min, 0.50 at 10/20 min (the cap, so ≤ 0.5 holds), Auto 50 % coins / 0 Gems / post-gate; 8 first delve 25 s, first vine at x = 0, no grass-sim pattern. Nothing found that removes delve risk, depth, or the boss gate.

## Findings

### 1. Major — M5 build order contradicts itself
- **Files:** `docs/gdd/00-master.md` locked decision 8 vs its own "Launch scope" last line; `docs/gdd/08-liveops-events.md` ("Why a weekly plan is possible"); `conductor/product.md`.
- **What is wrong:** locked-8 says "code for weeks 1–2 is **built before launch**" and 08 says "Week 1–2 Code items are built before launch (M5)", but 00's launch scope says "**M5 is built after the gate**" and product.md says "M5 … only after D1 ≥ 12 %". `conductor/tracks/m5.md` is exactly that weeks-1–2 code (darkness, Blood Bloom, daily shop) plus Mega-Pod/Auto-Delve/LiveOps. A builder cannot tell whether those exist in the V0.9 build. This is the old "scope change, grep every doc" mistake (LESSONS, round 6) recurring inside 00 itself.
- **Fix:** keep the author decision (M5 after the gate) and rewrite the two stale lines — locked-8: "weeks 1–2 code ships as M5 after the gate; weeks 3–6 code is specified first and built 2 weeks ahead"; 08: "Week 1–2 Code items are built in M5 (after the gate) and only switched on later". If M5 instead builds pre-launch, delete 00's last line and product.md's "only after".

### 2. Major — Zone 3 date fights the gate, and zone 3 is in no build list
- **Files:** `docs/gdd/04-economy-progression.md` (end of "Simulated pacing") vs `00-master.md` "Launch scope"; also 08 week-1 row, `conductor/tracks/m5.md`.
- **What is wrong:** 04 says "Rebirth 5 lands on about day 6–7. The first Saturday update (zone 3) **must ship by day 7**." 00 gates every update behind D1 ≥ 12 % with no date — if the gate takes two weeks both cannot hold, and the player then hits the Rebirth-5 wall (366 min, sim v10) with no new zone. Zone 3 rows + 2 hero rows (08 week 1, "C" config) appear in no milestone, no track and neither launch list, so nobody plans them.
- **Fix:** write one rule in 00 and repeat it in 04 and product.md, e.g. "config content (zone 3 rows, 2 hero rows) ships on the first Saturday after soft launch, gate or no gate, no later than day 7; M5 code waits for the gate" — or drop "must ship by day 7" from 04 if the gate wins.

### 3. Minor — FTUE step 7 can never log
- **Files:** `06-ux-hud-offers.md` FTUE step 8; `09-tech-architecture.md` `ClientEvent`.
- **What is wrong:** the first bank pays exactly 50 Gems = 1 summon. A player who summons before buying the first upgrade jumps `FtueStep` 6 → 8 ("server-set steps also only move forward"), so `ftue_step` 7 (`first_upgrade`) never logs for that player. The soft-launch gate reads this funnel (10), so step 7 completion drops below step 8 — an inversion that reads as a data bug.
- **Fix:** in 09/06 add: each server-set step logs once when its condition first holds, even if `FtueStep` already passed it (`FtueStep` itself stays monotonic for gating).

### 4. Minor — hanging thorn positions past 200 m undefined
- **File:** `02-combat-math.md`, hazards table.
- **What is wrong:** positions are enumerated only inside zone 2 (112, 132, 152, 172, 192) while the lane "continues without end under zone 2's rules" past 200 m (02, bosses). Pods and thorn waves are unbounded; a builder must guess whether hanging thorns continue at 212, 232… .
- **Fix:** one line — "hanging thorns continue at 112 + 20k for every k the player reaches (still never on a pod)" or "stop after 192".

### 5. Minor — the guardrails' own tests are in no plan
- **Files:** `00-master.md` edge table "Test" column vs `design_draft.md` Verification Plan / item 6, `conductor/tracks/m1.md`.
- **What is wrong:** guardrail 2 requires "coins per column and drain per second rise every metre in **Formulas self-tests**", but #6's `selfTest()` only checks Parity.json (5 fixed inputs) and m1's done-when does not mention it. Guardrail 1's test ("a passes-owning bot still loses its bag at Spore 0") cannot run in the sim — `econ_sim.py` never runs out of Spore (the bot always reserves the walk home) — and no playtest claims it.
- **Fix:** add `assert coin(i+1) > coin(i)` and the drain equivalent over 0..200 to `Formulas.selfTest()`; name a playtest step for guardrail 1 (force Spore to 0 owning Deep Lungs + 2× Coins).

**Also unapplied:** round-20 readiness finding 6 — `LeadHeroShiny` is still missing from 11's round-19 row (09 lists four attributes).

**Numbers verified:** `python tools/econ_sim.py --test` passes (odds at luck 10 = 49.61/13.33/33.32/3.67/0.067 %, matching 03); sim-v10 milestones, pass effects (234.1 / 323.6 / 236.5 / 335.6 / 348.9 / 200.3), the revenue math (net $0.0020 / $0.0083 / $0.0276 per DAU per day) and every economy.json key quoted in 01–13 match.
