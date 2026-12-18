# Round 20 Implementation Readiness Review

## GrassChopper-Edge Guardrails (`docs/gdd/00-master.md`)
All 8 guardrails pass across `docs/gdd/01`–`13`, `tools/economy.json`, `tools/econ_sim.py`, `docs/research/sim-v10-results.txt`, and `design_draft.md`:
1. **Risk the bag:** Spore 0 loses 100% of unbanked coins (`Keep Loot` 29 R$ is the only recovery; free only before `FirstBankDone`).
2. **Deeper pays more and drains faster:** `ColumnCoins(d)` and `SporeDrain(d)` both scale with `d`; depth and bag stay on the HUD.
3. **Retreat cost:** Recall requires a 2.5 s still hold above 30% Spore or costs 25% of the bag below 30%; no free instant teleport is sold.
4. **Cutting feel:** 1 m columns, hit-stop, combo pitch, +1 cut width every 5 Blade levels (max 6), blade glow and damage-number scaling across levels 1–40, first upgrade at 24 s.
5. **Jungle fights back:** 20 s regrowth, thorn waves from 40 m, hanging thorns from 112 m, aerial pods from 10 m.
6. **Boss gates:** Zone bosses at 100 m and 200 m (`80 × ColumnHP`); no product or upgrade sets `ZoneCleared`.
7. **Risk-free income stays secondary:** Offline Dojo is 0.24× active median at 60 min/day and capped at `0.5 × LastSessionBanked` (0.50 at 10 and 20 min/day in `sim-v10-results.txt`). Auto-Delve pays 50% coins, 0 Gems, stops after 2 hazard hits, and ships post-soft-launch.
8. **Short, tense loops:** Base Spore 25 s, first vine at `x = 0`, first bank inside minute 1. No banned grass-sim patterns (open fields, coin-bought gates, pet-egg main progression, AFK zones, clickers).

## Findings

### 1. Major — Contradiction on monetization scope (`design_draft.md` Goals vs `docs/gdd/05-monetization.md`)
- **What is wrong:** `design_draft.md` (Goals, **G8**) states `"everything bought can be earned by play"`. In `05-monetization.md` (Principles & Game passes), the 6 Game Passes (`VIP` 299 R$, `2× Coins` 399 R$, `Lucky Summoner` 449 R$, `+1 Squad Slot` 299 R$, `Deep Lungs` 199 R$, `Skip Summon Animation` 99 R$) are Robux-only and cannot be earned by play.
- **Fix:** Update `design_draft.md` G8 to `"all zones, bosses, and hero rarities are reachable without Robux; passes sell speed, luck, convenience, and flex, never access"`.

### 2. Minor — FTUE Epic reveal condition in hub (`docs/gdd/09-tech-architecture.md` vs `04-economy-progression.md`)
- **What is wrong:** `04-economy-progression.md` (Currencies) and `09-tech-architecture.md` (`InitState`) gate the 45 s FTUE Epic (`ryo_thunderstep`) full reveal on `FirstBankDone`. However, `09` (Data → Join) states `"The FTUE Epic granted while the player is already in the hub is revealed at once"`, which would trigger before `FirstBankDone` if a player stands in the hub for 45 s.
- **Fix:** Change `09` (Data → Join) to `"granted while the player is already in the hub and FirstBankDone is true is revealed at once"`.

### 3. Minor — `LastSessionBanked` write timing left to builder (`docs/gdd/09-tech-architecture.md` Data, `design_draft.md` #15)
- **What is wrong:** `09` defines `LastSessionBanked` as coins banked in the last session that banked anything, but neither `09` nor `design_draft.md` #15 specifies when `Economy.luau` overwrites the saved key. Updating it only on `PlayerRemoving` risks losing it on a server crash; overwriting it on every bank without an in-memory session accumulator would lose earlier banks in the same session.
- **Fix:** Specify in `design_draft.md` #15: after `dojoPayoutOnJoin` reads `LastSessionBanked` at join, `Economy` accumulates `sessionBanked` in memory and writes `profile.Data.LastSessionBanked = sessionBanked` on each `onBank` where `sessionBanked > 0`.

### 4. Minor — FTUE `onOutOfSpore` guard missing in `design_draft.md` #13 (`Lane.luau`)
- **What is wrong:** `06-ux-hud-offers.md` (FTUE) states `"FTUE out-of-Spore runs do not count toward the Deep Lungs streak"`, and `design_draft.md` #13 says pre-`FirstBankDone` out-of-Spore banks through the normal bank path, but does not state whether `onOutOfSpore` is suppressed.
- **Fix:** In `design_draft.md` #13 (`outOfSpore`), state explicitly: do not fire `onOutOfSpore` while `not FirstBankDone` (or have `Economy` ignore it).

### 5. Minor — `RedeemCode` return payload omits `gems` (`docs/gdd/09-tech-architecture.md` Networking)
- **What is wrong:** `RedeemCode` returns `{ok, err?}` without the granted Gem count, forcing the client to diff `State.Gems` to display a reward toast.
- **Fix:** Return `{ok = true, gems = amount}` on success in `09` Networking and `design_draft.md` #15.

### 6. Minor — Stale attribute list (`docs/gdd/11-risks-alternatives.md` vs `09-tech-architecture.md`)
- **What is wrong:** `09` (Soft-launch stubs) lists 4 public Player attributes (`LeadHeroId`, `LeadHeroShiny`, `Rebirths`, `IsVip`), while `11` (round 19 table) omits `LeadHeroShiny`.
- **Fix:** Add `LeadHeroShiny` to `11` (round 19 table).

## Parity & Numbers Check
- `tools/economy.json` keys, `tools/econ_sim.py` formulas (`hp`, `coin`, `drain`, `boss_cols = 80`, `dojo_rate = 0.0015`, `dojo_cap_last_session = 0.5`, `roster = [3, 2, 3, 2, 1]`), and `docs/research/sim-v10-results.txt` milestones (first upgrade 24 s, zone 1 boss 17.0 min, zone 2 boss 105.5 min, Rebirth 5 366.0 min, offline/active 0.24 at 60 min/day and 0.50 at 10/20 min/day) match `docs/gdd/00`–`13` and `design_draft.md`.
