# Round 21 Review — Inventive Catalyst (Final Round)

## TRIZ Contradiction Audit (Mode: BRAINSTORM)
No false compromise detected in the V1 architecture. Prior rounds resolved the core state-ownership, receipt-atomicity, and signal-decoupling contradictions (`Lane` single-writer + `Bootstrap` signal wiring, `LastKeepLootBag` non-blocking late-receipt recovery, and `Profile:Save()` coalescing).

## GrassChopper-Edge Guardrails (`00-master.md`)
All 8 guardrails hold across `01`–`13`, `tools/economy.json`, `docs/research/sim-v10-results.txt`, `design_draft.md`, and `conductor/*.md`:
- Risk on every delve (100% bag loss at Spore 0; Keep Loot 29 R$ only; free only before `FirstBankDone`), non-free Recall (2.5 s still hold or 25% bag fee under 30%), depth scaling (`ColumnCoins` and `SporeDrain` both rise with `d`), active cutting + 3-use jumping + boss gates, Dojo capped at 0.24× median / ≤ 0.5× `LastSessionBanked`, and Auto-Delve at 50% coins / 0 Gems (M5).

## Builder-Blocking Contradiction Found

### 1. [Major] `conductor/tracks/m2.md` requires `ftue_step` 5 & 8 before M3 builds Heroes/Summon
- **Files:** `conductor/tracks/m2.md` (lines 3–5) vs `conductor/tracks/m3.md` (line 3) and `docs/designs/slash-the-jungle-v1.md` / `design_draft.md` (items #5 `Heroes.luau`, #7 `SummonOdds.luau`, #16 `Summon.luau`).
- **What is wrong:** `conductor/tracks/m2.md` lists `FTUE steps` in M2 scope and sets its Done-when gate to `ftue_step events 1–8 fire in order`. However, `ftue_step` 5 (`epic_granted`: Ryo Thunderstep added to `Squad`) and `ftue_step` 8 (`second_summon`: first real summon) depend on `Heroes.luau`, `SummonOdds.luau`, `Summon.luau`, and the Summon/Squad panels, which are all scoped to **M3** (`conductor/tracks/m3.md`, `design_draft.md` lines 178, 217). A builder verifying M2 cannot pass `ftue_step` 1–8 without pulling M3 modules into M2.
- **Concrete fix:** Update `conductor/tracks/m2.md` Done-when to check `ftue_step` events `1–4, 6–7` in order (the delve, Spore warning, upgrade affordable, first bank, and first upgrade steps), and move verification of `ftue_step` `5` and `8` (`1–8` end-to-end) into `conductor/tracks/m3.md` Done-when.
