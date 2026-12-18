# Round 19 Review — Comprehension (Mode: BRAINSTORM)

## 1. [Major] `design_draft.md` (#20 Bootstrap) vs `09-tech-architecture.md` (`InitState`): Missing `FirstBankDone` guard on FTUE Epic reveal
- **What is wrong:** `design_draft.md` #20 says `Bootstrap` sends a pending FTUE Epic `SummonResult` right after `InitState` when `FtueEpicGranted and not FtueEpicRevealed`. However, `09-tech-architecture.md` (`InitState`), `04-economy-progression.md` (Currencies), and `06-ux-hud-offers.md` (FTUE step 5) all require `and FirstBankDone` so the reveal waits until the first bank if the player leaves after 45 s and rejoins before banking.
- **Concrete fix:** Update `design_draft.md` #20 to `FtueEpicGranted and not FtueEpicRevealed and FirstBankDone`.

## 2. [Major] `06-ux-hud-offers.md` (FTUE) & `09-tech-architecture.md` (Networking): Recall wave-block dependency and `Input` load order
- **What is wrong:** `06` states that blocking Recall hold when a warned thorn wave is `< 2.5 s` (`recall.wave_block_s`) away is "client-only in `Input`". Two comprehension/build gaps:
  1. `09` (`Hazard`) sends `{x = serverX + 15 m, atUtc = now + 0.8 s}` with wave speed `12 m/s`. A newly warned wave arrives in `0.8 + 15 / 12 = 2.05 s`, which is always `< 2.5 s`, and already-spawned rolling waves must also be tracked until they pass `serverX`.
  2. `09` loads `Input` *before* `LaneView`, which owns the pooled waves. `Input` cannot read `LaneView` directly without reversing or breaking the load order.
- **Concrete fix:** Store active/warned wave arrival times in `ClientState` (updated by `Hazard` and `LaneView` / `Heartbeat`) and have `Input` read `ClientState.nextWaveEtaS() < Economy.recall.wave_block_s`.

## 3. [Major] `06-ux-hud-offers.md` (FTUE step 8) & `09-tech-architecture.md` (`ClientEvent`): "Second summon" wording and forward-only server steps
- **What is wrong:**
  1. `06` FTUE step 8 says "second summon done (any summon or free summon after the first bank while `FtueStep < 8`)". Step 5 (Ryo at 45 s) is a scripted grant, not a summon, so step 8 is actually the player's **first** summon (second hero). A builder reading "second summon" may gate step 8 on 2 summons.
  2. `09` specifies that client-sent FTUE steps (1, 3, 4) only move `FtueStep` forward, but does not state this for server-set steps (2, 5, 6, 7, 8). If a player summons after step 6 (first bank, +50 Gems) before buying an upgrade (step 7), `FtueStep` becomes 8 and a naive `buyUpgrade` could overwrite it back to 7.
- **Concrete fix:** Change `06` step 8 to "first summon done (second hero)" and state in `09` that server-set `FtueStep` updates also guard `if FtueStep < N`.

## 4. [Major] `09-tech-architecture.md` (Soft-launch stubs) & `00-master.md`: Unspecified `MegaPod` stub API and V0.9 `Codes` button
- **What is wrong:**
  1. `09` states `MegaPod.luau` is an M1 stub whose `exitMegaPod` does nothing, but `Bootstrap` must build `InitState` ("Mega-Pod state") from `MegaPod` at join. The stub's `getState()` method and return shape are omitted.
  2. `00` says V0.9 includes "codes from the `Events.luau` defaults table", while `09` (`Events.luau`) defaults `codes = {}` and `06` puts `Codes` in `More [≡]`. A builder must guess whether to hide `Codes` in V0.9 when `codes` is empty or show an empty input box.
- **Concrete fix:** Specify `MegaPod.getState()` returning `{active = false, nextAtUtc = 0}` on the M1 stub in `09`, and state in `06`/`00` that `Codes` stays visible in `More` in V0.9 (rejecting unknown codes cleanly).

## 5. [Major] `02-combat-math.md` (Big numbers) & `04-economy-progression.md`: `round3` formula missing from the GDD
- **What is wrong:** `02` and `04` specify that costs use "3 significant digits (`round3`)" and give one example (`round3(123456) = 124000`), but never define the rounding direction (`ceil`) or the `< 1000` rule (`math.ceil(x)`). A builder reading the GDD and `design_draft.md` cannot implement `Formulas.round3` without inspecting `tools/econ_sim.py`.
- **Concrete fix:** Add the exact formula to `02-combat-math.md`: for `x < 1000`, `ceil(x)`; else `ceil(x / p) * p` where `p = 10^(floor(log10(x)) - 2)`.

## 6. [Minor] `07-audio.md` & `06-ux-hud-offers.md` (`musicVol`): Background music is unspecified
- **What is wrong:** `06` has a `musicVol` slider (default 0.5) and `07` defines a `Music` SoundGroup with `-10 dB` ducking during reveals and boss kills, but `07`'s sound list has no music entry. A builder creating `Sounds.luau` and `Audio.luau` must guess whether V1 has 1 looping track, per-zone tracks, or none.
- **Concrete fix:** Add a `Music` row to `07-audio.md` (e.g., 1 looping Creator Store jungle track in V1, or "none in V1; `Music` SoundGroup wired for later").

## 7. [Minor] `design_draft.md` (#12 `PlayerData.luau`): Missing `isRestricted(player)` API
- **What is wrong:** `03`, `05`, and `09` require `Summon` and `Receipts` to check `ArePaidRandomItemsRestricted` server-side, and `09` puts the `PolicyService` call in `PlayerData`, but `design_draft.md` #12 omits `isRestricted(player)` from `PlayerData.luau`'s interface.
- **Concrete fix:** Add `isRestricted(player) -> boolean` to `design_draft.md` #12.

## 8. [Minor] `03-heroes-summons.md` (Look) vs `12-art-style.md` (Heroes): 7-part rig count
- **What is wrong:** `03` lists "head, torso, 4 limbs, a hair accessory, 7 parts", while `12` lists `HumanoidRootPart, Torso, Head, 4 limbs` (7 parts *before* hair).
- **Concrete fix:** Update `03` to "7-Part rig (`HumanoidRootPart`, `Torso`, `Head`, 4 limbs) plus shared hair model (≤ 20 parts total)".
