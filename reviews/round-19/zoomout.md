# Round 19 Review — Zoom-Out Architect (BRAINSTORM)

## 1. Major — `02-combat-math.md` (§Bosses, §Server checks): `CutBatch` dead-column `100 × zone` contradiction
`02` (L59) states a late `CutBatch` entry for dead column `100 × zone` goes to the boss (`-zone`), while `02` (L103) says any dead column advances to the first living column up to `serverX + 2 m` (column `101`, which L102 drops as `> 100 × (ZoneCleared + 1)`). A builder must guess which rule runs first.
- **Fix:** In `02` (L101–103) and `design_draft.md` (#13), specify exact precedence in `Lane.onCutBatch`: if `index == 100 * (ZoneCleared + 1)` and that column is dead, rewrite `index = -(ZoneCleared + 1)` *before* running the boss rule (L101) and the living-column advance (L103).

## 2. Major — `00-master.md` (§Launch scope) vs `01`, `06`, `09`: V0.9 soft-launch dead portal and menu items
`00` defers Mega-Pod and `LiveOps/Schedule` to post-gate M5, and `09` (L133) hides only the Auto-Delve toggle. However, `01` (L48) places a Mega-Pod portal at `x = −10 m` (permanently dim and non-functional in V0.9), and `06` (L33) puts **Codes** and **Update notes** in `More [≡]` while `Events.luau` defaults to `codes = {}` and `notes = {version = 0, text = ""}` (`design_draft.md` #5). Shipping dead interactables in soft launch hurts first-impression quality.
- **Fix:** In `00`, `06`, and `design_draft.md` (#5, #22, #23), gate the `x = −10 m` portal part on M5, hide `Update notes` when `notes.version == 0`, and either hide `Codes` until M5 or seed 1 launch code in `Events.luau`.

## 3. Major — `05-monetization.md` (§Game passes) & `tools/econ_sim.py`: `+1 Squad Slot` (299 R$) is unsimulated
Every other gameplay pass (`VIP`, `2× Coins`, `Lucky`, `Deep Lungs`) has a `sim-v10-results.txt` run. `+1 Squad Slot` (299 R$) does not: `econ_sim.py` (L41) hardcodes `E["squad_size"]` (3) without checking `owned=extra_slot`. A 4th hero adds +80% to +200% damage from minute 0, potentially beating `2× Coins` (399 R$) for 100 R$ less.
- **Fix:** Update `econ_sim.py` L41 to `E["squad_size"] + pv("extra_slot", "squad_add", 0)`, run `python tools/econ_sim.py 30 10 owned=extra_slot`, append to `sim-v10-results.txt`, and confirm 299 R$ vs `2× Coins` (399 R$).

## 4. Major — `02-combat-math.md` (§Vines and bosses) vs `tools/econ_sim.py` L31: `SporeDrain` zone boundary off-by-one
`econ_sim.py` (L31) indexes `zones` with `int(d // 100)` (0-based), so at `d = 100` (Zone 1 boss) it reads Zone 2's `drain_mult`. `Formulas.luau` uses `zoneAt(i)` (`ceil(i / 100)`), so column 100 uses Zone 1's `drain_mult`. Silent in V1 (`1.0` for both), but will drift when Zone 3 ships with `drain_mult > 1.0`.
- **Fix:** Align `econ_sim.py` L31 to `min(max(0, (d - 1) // 100), len(E["zones"]) - 1)` (or explicitly use Zone `z` for boss `z`) and add `d = 100` `sporeDrain` to `Parity.json`.

## 5. Minor — `09-tech-architecture.md` (§Data, L112, L115): Unverified `ProfileStore` hooks in `saveAndWait`
`09` marks `Profile.OnSave`/`OnAfterSave` as `UNVERIFIED` in ProfileStore 1.0.3, yet `Receipts` and `PlayerData.saveAndWait` rely on them for `inFlight` tracking.
- **Fix:** Check `ProfileStore.luau` in M1 before implementing `saveAndWait`; if those signals do not exist, track `saveInFlight[player]` directly around `Profile:Save()` inside `PlayerData.luau` (simpler, zero dependency on internal ProfileStore hooks).

## 6. Minor — `03-heroes-summons.md` (§Duplicates, L66) vs `04` (L21): Auto-equip on full squad for Starter Pack / Day-7
`04` (L21) specifies that the 45 s FTUE Epic takes `Squad[1]` and trims `Squad`. `03` (L66) says new heroes auto-join only while a slot is free. A builder must decide what happens when a player with 3 Rares buys the 49 R$ Starter Pack (`kaida_emberfang`, Legendary) or claims Day-7 (`hayate_tidecutter`).
- **Fix:** Specify in `03` that milestone/paid grants (`Starter Pack`, `Day 7`) auto-replace the lowest-bonus hero in `Squad` if full and strictly weaker; normal summons only fill empty slots.

## 7. Minor — `03-heroes-summons.md` (§Luck, L28) & `05-monetization.md`: `Mega-Pod` + `Server Luck` shared +1.0 cap
`ServerBoost` caps `paidLuckUntil` (+1.0) and `megaPodLuckUntil` (+0.25) together at +1.0, so buying 199 R$ Server Luck during a 5-min Mega-Pod buff wastes +0.25 for 5 minutes.
- **Fix:** Allow `megaPodLuckUntil` (+0.25) to stack additively with `paidLuckUntil` (+1.0) to +1.25 (still bounded by `luck_cap = 10`).
