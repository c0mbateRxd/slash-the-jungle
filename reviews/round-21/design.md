# Design Critic Review — Round 21 (Final)

**Scope audited:** `docs/gdd/00-master.md` through `13-toolchain.md`, `design_draft.md`, `docs/designs/slash-the-jungle-v1.md`, `tools/economy.json`, `tools/econ_sim.py`, `docs/research/sim-v10-results.txt`, `docs/LESSONS.md`, and `conductor/*.md`.

## GrassChopper-Edge Guardrails (00-master.md)

All 8 guardrails hold:
1. Spore 0 loses 100% of the unbanked bag; Keep Loot (29 R$) is the only recovery path (FTUE before `FirstBankDone` is free).
2. `ColumnCoins` and `SporeDrain` both scale with depth `d`; depth and bag stay on the HUD.
3. Recall requires a 2.5 s still hold (>30% Spore) or a 25% bag fee (<30% Spore); no free Recall is sold.
4. Cutting is automatic with hit-stop, chunk particles, combo pitch, coin pop, and visible blade/width/damage-number scaling every 5th Blade level.
5. Regrowth (20 s), thorn waves (from 40 m), hanging thorns (from 112 m), and aerial pods (from 10 m) are active.
6. Zone bosses at 100 m / 200 m require the weak-point Slam; no skip is sold.
7. Offline Dojo is 0.24× active median at 60 min/day and capped at 0.5× `LastSessionBanked` at 10/20 min/day; Auto-Delve pays 50% coins, 0 Gems, stops after 2 hazard hits, and ships post-soft-launch (M5).
8. First upgrade lands at 24 s, first bank < 1 min, delves stay 25 s–3 min, first vine at `x = 0`.

## Findings

### 1. Minor — `conductor/workflow.md` (line 4) vs `design_draft.md` (#2) & `09-tech-architecture.md`
- **Issue:** `conductor/workflow.md` states `Numbers change only in tools/economy.json (copied to src/shared/Config/Economy.json at build)`, whereas `design_draft.md` (#2), `09-tech-architecture.md`, and `docs/LESSONS.md` specify *moving* `tools/economy.json` to `src/shared/Config/Economy.json` at M1 and updating `tools/econ_sim.py` to read `src/shared/Config/Economy.json` directly. An M1 worker reading `conductor/workflow.md` could leave both files in place and reintroduce config drift.
- **Fix:** Update `conductor/workflow.md` line 4 to: `Numbers live in tools/economy.json until M1, then move to src/shared/Config/Economy.json (read by both Rojo and tools/econ_sim.py).`

## Verdict

No blockers, no major issues, no economy/simulator mismatches, no Roblox policy gaps, and no GrassChopper-edge violations remain. Aside from the 1-line `conductor/workflow.md` wording sync above: **Nothing left to change.**
