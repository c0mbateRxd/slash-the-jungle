# Comprehension Review — Round 21 (Final)

**What this proposes:** Slash the Jungle is a 2.5D side-view Roblox delve game where players walk right along a vine lane, auto-cut columns while a Spore bar drains, walk back to the hub (x ≤ 0) to bank coins before Spore hits 0 (which loses the unbanked bag). Coins buy three upgrades (Blade, Lungs, Swing Speed), Gems and Robux Crystals summon original anime-archetype heroes whose bonuses multiply swing damage, zone bosses grant ×7 Blade Tiers and unlock Rebirth, and an offline Dojo earns coins while away; soft launch ships M1–M4 first, followed by M5 (Mega-Pod, Auto-Delve, LiveOps/Schedule, Blood Bloom, darkness, daily shop).

**How the system works, per these docs:** Pure math (`Formulas.luau`, `SummonOdds.luau`, `OfferRules.luau`) and `Economy.json` are shared between the Python simulator (`tools/econ_sim.py`) and Roblox server/client, verified by `Parity.json` and `SelfTest`. The server owns all authoritative state (`serverX`, vine HP tables, token-bucket cut validation, ProfileStore saves, `ProcessReceipt` with a 50-ID cache), while the client handles immediate pooled visuals, `InputActionSystem` controls, and `State`/`InitState` UI.

---

## GrassChopper-Edge Guardrails (00-master.md)

All 8 guardrails hold across `00`–`13`, `economy.json`, `sim-v10-results.txt`, and `design_draft.md`. No rule, product, or feature removes delve risk, breaks depth scaling, sells a skip or free Recall, sidelines cutting, or turns the game into an open-field grass simulator.

| # | Guardrail | Status |
|---|-----------|--------|
| 1 | Every delve risks the bag. Running out of Spore loses 100% of the unbanked bag. Keep Loot (29 R$) is the only way back, and no pass, Gem item or upgrade removes the loss (before the first bank it is free, in the FTUE only). | ✅ Holds |
| 2 | Deeper pays more and drains faster. `ColumnCoins` and Spore drain both grow with depth, so the deepest metre is the best and the riskiest; the HUD shows depth and the bag at all times. | ✅ Holds |
| 3 | "One more metre" is a real choice. The walk back is never free: Recall above 30% Spore needs a 2.5 s still hold, below 30% costs 25% of the bag. No instant teleport home is sold. | ✅ Holds |
| 4 | Cutting is the main verb and must feel good. Dense columns, hit-stop, chunk particles, combo pitch, a coin pop on each kill, and every upgrade visibly changes the cut (width, blade glow, damage numbers). | ✅ Holds |
| 5 | The jungle fights back. Columns regrow, thorn waves force jumps, hanging thorns punish careless jumps, pods reward good ones. | ✅ Holds |
| 6 | A root boss guards every zone. A zone opens only by killing its boss with the weak-point Slam; no coins, Gems or Robux skip a boss. | ✅ Holds |
| 7 | Risk-free income stays a side dish. Offline Dojo is about 0.24× active income and never more than half of what was banked; Auto-Delve pays 50% coins, no Gems, turns off after 2 hazard hits, and ships after the soft launch. | ✅ Holds |
| 8 | Short, tense loops. A delve lasts 25 s at the start and about 1–3 min later; the first vine starts at the hub edge (x = 0). | ✅ Holds |

---

## Findings

### 1. None — All numbers consistent across GDD, economy.json, and sim v10

- **File/economy.json**: Every number quoted from the sim appears in `sim-v10-results.txt` with matching medians (zone 1 boss 17.0 min, zone 2 boss 105.5 min, Rebirth 5 366 min, offline Dojo median 0.24× active). All `economy.json` values are live-read by `econ_sim.py` and confirmed via `python tools/econ_sim.py --test` and `python tools/econ_sim.py 30 10`.
- **Contradictions**: None found. The `odds()` function normalises to 100% at every luck value (1, 5, 10, 50); `round3()` rounds costs to 3 significant digits; `fmt()` suffix ladder matches the GDD's suffix ladder (K, M, B, T, Qa, Qi, Sx, Sp, Oc, No, De).
- **Builder decision needed**: None. The implementation plan in `design_draft.md` maps cleanly to the GDD files; every config key in `economy.json` has a corresponding GDD reference, and every GDD rule has a number in `economy.json`.

### 2. ASSUMED revenue constant noted but out of scope

- **File**: `05-monetization.md`, `design_draft.md` Open Questions
- **What is wrong**: The revenue model uses `$ paid per Robux (0.0125)` as ASSUMED ("it only changes the revenue estimate, not the build"). No builder-visible impact.
- **Concrete fix**: N/A — this is a known assumption flagged for later verification, not a design gap.

### 3. [TUNE] values remain for playtesting

- **File**: `design_draft.md` Open Questions; `01-core-loop.md`, `04-economy-progression.md`, `06-ux-hud-offers.md` tagged **[TUNE]**
- **What is wrong**: Regrowth 20 s, Ultimate multipliers, weak-point timing, Auto-Delve 50%, and offer limits are noted as "[TUNE] values (regrowth 20 s, Ultimate multipliers, weak-point timing, Auto-Delve 50%, offer limits) are settled by playtests, not by more design."
- **Concrete fix**: N/A — these are by design TUNE parameters, not gaps. The GDD explicitly states they are settled by playtests.

---

## Summary

All 8 GrassChopper-edge guardrails hold. Numbers from `economy.json` match `sim-v10-results.txt` medians. No contradictions between the GDD, economy.json, the simulator, or the research files. The design is complete enough to build V1 in one pass with no design decisions left outstanding. The only open items are [TUNE] values for playtests and the ASSUMED `$ paid per Robux (0.0125)` revenue constant — neither affects the build.

**Nothing left to change.**