# Round 21 Review — Codebase Details

Nothing left to change.

## Scope checked
- `docs/gdd/00-master.md` through `13-toolchain.md`
- `design_draft.md` and `docs/designs/slash-the-jungle-v1.md` (identical)
- `tools/economy.json`, `tools/econ_sim.py`, `docs/research/sim-v10-results.txt`
- `conductor/product.md`, `conductor/tech-stack.md`, `conductor/workflow.md`, `conductor/tracks/m1.md`–`m5.md`
- `docs/LESSONS.md`

## Verification summary
- **Numbers & simulator parity:** Every milestone, median/p10/p90 timing, pass effect, and offline Dojo share in `00-master.md`, `04-economy-progression.md`, `10-launch-analytics.md`, and `design_draft.md` matches `docs/research/sim-v10-results.txt` and `tools/economy.json`. `Formulas.luau` 1-based column indexing (`d = i - 1`), `bossHp(zone)` (`80 * columnHp(100 * zone + 1)`), `zoneAt(i)`, and `dojoPerSec` (`columnCoins(bestDepth + 1)`) align with `tools/econ_sim.py` and `Parity.json`.
- **Build plan & conductor alignment:** `design_draft.md` and `docs/designs/slash-the-jungle-v1.md` match `09-tech-architecture.md` module load order, remote contracts, `DataSchema` v1 keys/defaults, `ProfileStore` `saveAndWait` receipt flow, and M1–M4 soft-launch stubs vs. M5 deferred features (`conductor/product.md`, `conductor/tracks/m1.md`–`m5.md`).
- **Roblox policy & monetization:** `SummonOdds.luau` normalizes weights at every luck value (cap 10), shows live odds and shared Gem/Crystal pity, fails closed on `PolicyService`, hides all paid random items and luck products in restricted markets, strips Crystals from Starter Pack, and swaps VIP to `vip.restricted_coin_mult` (1.25× bag coins only).
- **The 8 GrassChopper-edge guardrails:** All 8 guardrails in `00-master.md` hold with no skips, free Recalls, coin-bought zone gates, or risk-free income exceeding the caps.
