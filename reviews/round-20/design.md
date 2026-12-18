# Round 20 Design Critic Review (BRAINSTORM)

Target: `docs/gdd/00-master.md` through `13-toolchain.md`, `design_draft.md`, `tools/economy.json`, `tools/econ_sim.py`, `docs/research/sim-v10-results.txt`.

## GrassChopper-Edge Guardrails (8/8)
All 8 guardrails in `00-master.md` hold. Risk of 100% bag loss, depth scaling (`15 × 1.0745^d × (1 + d/25)` coins vs `(1 + d/40)` drain), Recall cost (`2.5 s` still hold or `-25%` under `30%` Spore), boss Slam gates, and offline Dojo share (`0.24×` median at 60 min/day, `0.50×` at 10/20 min/day in `sim-v10-results.txt`) are intact with no grass-simulator drift.

## Findings

### 1. [Major] `Slam` airborne state contradiction (`Jumping or Freefall` vs `Freefall` only)
- **Where:** `docs/gdd/01-core-loop.md` ("Why jumping matters"), `docs/gdd/02-combat-math.md` ("Server checks") vs `docs/gdd/09-tech-architecture.md` ("Networking" → `Slam`), `design_draft.md` (#14 `Combat.luau`).
- **What is wrong:** `01` and `02` specify `Jumping or Freefall`, whereas `09` and `design_draft` #14 specify `Freefall` only. If the builder follows `09`/`design_draft`, tapping Jump again near the apex while the Humanoid is still in `Jumping` will be rejected by the server, making Slam feel broken on mobile.
- **Fix:** Update `09-tech-architecture.md` (`Slam` row) and `design_draft.md` (#14 `Combat.luau`) to `Jumping or Freefall`. Keep `slam_cooldown_s = 1.0` to prevent double-triggering on takeoff.

### 2. [Major] ProfileStore session-lock leak on fast disconnect in `PlayerData.start`
- **Where:** `docs/gdd/09-tech-architecture.md` ("Data" → Join), `design_draft.md` (#12 `PlayerData.luau`).
- **What is wrong:** `StartSessionAsync` yields on DataStore I/O. If a player disconnects before it returns, `PlayerRemoving` fires before the profile is stored in `PlayerData`, leaving the session locked until ProfileStore's lock expires and blocking the player's rejoin (`profile_lock_fail`).
- **Fix:** In `PlayerData.start(player)`, immediately after `StartSessionAsync` returns a profile, check `if not player:IsDescendantOf(Players) then profile:EndSession(); return nil end` before starting timers or calling `PolicyService`.

### 3. [Major] `LastSessionBanked` session accumulator is unspecified
- **Where:** `docs/gdd/04-economy-progression.md` ("Offline Dojo"), `docs/gdd/09-tech-architecture.md` ("Data" → Other), `design_draft.md` (#15 `Economy.luau`).
- **What is wrong:** `09` states `LastSessionBanked` holds coins banked in the last session that banked anything, leaving it unchanged if nothing is banked. `design_draft` #15 does not specify a session-local `sessionBanked[player]` counter. Without it, a builder will either zero `LastSessionBanked` at join (breaking the 30-second check-in protection) or add today's banks onto yesterday's `LastSessionBanked` (inflating the `0.5 × LastSessionBanked` Dojo cap).
- **Fix:** In `Economy.luau`, keep `sessionBanked[player] = 0` in memory (cleared on `PlayerRemoving`). On `onBank(player, coins)` (`coins > 0`), set `sessionBanked[player] += coins` and `profile.Data.LastSessionBanked = sessionBanked[player]`.

### 4. [Minor] Starter Pack / Day-7 squad-replacement rule omitted in `design_draft.md`
- **Where:** `docs/gdd/03-heroes-summons.md` ("Duplicates and storage") vs `design_draft.md` (#16 `Summon.luau`).
- **What is wrong:** `03` states a Starter Pack or day-7 hero replaces the weakest squad member if stronger when the squad is full, while `design_draft` #16 only says "a new entry auto-joins a free squad slot." It is also ambiguous whether a duplicate star-up on an unequipped hero from those grants triggers replacement.
- **Fix:** Add `replaceIfFull: boolean` to `Summon.addHero(profile, heroId, shiny, replaceIfFull)` (true only for Starter Pack and day-7). When `replaceIfFull` is true and the squad is full, if the granted/upgraded hero is not in `Squad` and its `heroBonus` exceeds the lowest `heroBonus` in `Squad`, swap it in.

### 5. [Minor] `weakStartUtc` not cleared on boss kill; 0-coin FTUE `outOfSpore` ambiguity
- **Where:** `docs/gdd/02-combat-math.md` ("Bosses", "Server checks"), `design_draft.md` (#13 `Lane.luau`).
- **What is wrong:** (a) `02` clears `weakStartUtc = 0` on leaving a boss, not on killing it, which leaves the client weak-point visual active while the player continues past `100 × zone`. (b) Before `FirstBankDone`, `01` banks on `outOfSpore`, but `09` fires `onBank` only when `bag > 0`—leaving a 0-coin player stuck with `FirstBankDone = false`.
- **Fix:** (a) Set `weakStartUtc = 0` and push it in `State` on boss kill in `Lane.damageBoss`. (b) In `outOfSpore` while `not FirstBankDone` and `bag == 0`, teleport to hub with `State.outOfSpore = true` without awarding the 50 first-bank Gems.

### 6. [Minor] Blade glow step wording in `12-art-style.md`
- **Where:** `docs/gdd/12-art-style.md` (last line).
- **What is wrong:** Says "Every Blade level makes the blade's glow longer and brighter (8 steps across levels 1–40)," which is 1 step per 5 levels (matching `cutWidth` in `02`), not every level.
- **Fix:** Change to "Every 5th Blade level (8 steps across levels 1–40), matching cut width."

## Numbers Cross-Check
`economy.json` keys, `SummonOdds` at luck 10 (`49.6% / 13.3% / 33.3% / 3.67% / 0.067%`), `Rebirth 6` `2^53` crossing (`2.24e16`), `roster` `[3,2,3,2,1]`, and `passes` keys all match `sim-v10-results.txt` and `design_draft.md`.
