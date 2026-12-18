# 01 · Core Loop and Mechanics

Part of the [GDD master](00-master.md). Numbers come from `tools/economy.json` and `tools/econ_sim.py` unless tagged **[TARGET]** or **[TUNE]**.

## The 3-minute loop

| Step | What the player does | Rule |
|---|---|---|
| 1. Delve | Holds right (stick or D) in their own lane | Auto-swing cuts the vine columns in front of them (the client swings whenever a living column or boss is within 2 m ahead in +x, moving or not; it never swings backwards). A column's HP is `60 × 1.091^d` and its coins are `15 × 1.0745^d × (1 + d/25)` at depth `d` metres. |
| 2. Push or turn | Watches the Spore bar | Spore drains `1 + d/40` per second. Capacity is `25 + 4 × Lungs` seconds. The bar turns yellow at 50% and red at 30%. |
| 3. Retreat | Walks left | Columns cut more than 20 s ago **[TUNE]** grow back with 25% of their HP and pay 50% of a fresh column's coins (twice the coins per HP; `regrow_hp` × `regrow_coin` in economy.json). Walking speed is 8 m/s. |
| 4. Bank | Reaches the hub (x ≤ 0) | Banking is automatic: "+12.4M banked" pops up with a coin-burst sound (see [07](07-audio.md)). |
| 5. Spend | Taps Upgrades / Summon | Buy or Buy Max on one vertical card list; see [04](04-economy-progression.md). |
| 6. Boss | Reaches 100 m in the current zone | Heartroot fight. HP = 80 columns at the boss depth. Keep enough Spore for the walk home; the fight gets the rest. |

Running out of Spore: the player is pulled back to the hub and loses 100% of the unbanked bag. The out-of-Spore screen offers **Keep Loot** (29 R$; a free rewarded-video option is a later update, once the game has the 2,000 monthly visitors Roblox requires for ads). This screen appears anyway; it is not a pop-up added for selling. With an empty bag there is nothing to keep: the player returns to the hub with an "Out of Spore" toast (`State.outOfSpore`, a one-shot key). Before the first bank (`FirstBankDone` false) running out of Spore banks the bag for free, so the FTUE never shows a paid prompt. The **bag holds Coins only**: Gems from pods and bosses go straight to the Gem balance and are never lost. Banking, Recall and running out of Spore put the character at the hub spawn (x = −5 m).

**Recall** is the second custom button (Spore drains only while x > 0 and refills instantly in the hub; the button budget is Skill + Recall + Jump; see [06](06-ux-hud-offers.md)). It is a rescue, not a ride home: it works only while Spore is red (under 30%), one tap returns the player at once, and the trip costs 25% of the bag; the button reads "Recall −25%" and is greyed out above 30%. Above 30% the only way home with the full bag is to walk, so every metre pushed is a metre to walk back (GrassChopper's tension). A 2.5 s still-hold Recall with the full bag was dropped in the final review: a bot using it reached Rebirth 5 in 169 min instead of 366. Skill only fires the Ultimate, so the two actions can never be confused.

## Why jumping matters (fixes GrassChopper's "jump is useless")

| Use | Mechanism | Reward |
|---|---|---|
| Thorn waves | From zone 1 at 40 m, a ground wave rolls toward the player every 6–9 s **[TUNE]** | Getting hit costs 4 s of Spore |
| Aerial gem pods | Floating pods 4 studs up, 1 per 15 m from 10 m ([02](02-combat-math.md)) | 5–15 Gems each; the main free Gem source besides playtime |
| Slam | Press Jump again in the air | Damage = 3 × swing damage on columns within 1 m either side (8 studs); the only attack that hits the boss's glowing weak point (×3). Server check: player Jumping or in Freefall and at least 1 s (`slam_cooldown_s`) since the last Slam |

## Zones (V1 ships zones 1–2)

| Zone | Depth | Hazard (from `Economy.json` `zones`) | Boss | Drop |
|---|---|---|---|---|
| 1 Rootwild | 0–100 m | thorn waves from 40 m | Heartroot | Blade Tier 2 (×7 damage) |
| 2 Thornmarsh | 100–200 m | thorn waves + hanging thorns (jump timing) | Heartroot Elder | Blade Tier 3 (a further ×7, ×49 total) + Rebirth unlocked |
| 3–5 | Saturday updates | darkness, aerial crystals, boss rush | | |

The Blade Tier jump came from the simulator. Without it, zone 2 took 209 minutes (median), a GrassChopper-style grind. With ×7, the median player beats zone 2's boss at 105.5 min (sim v10).

## Squad behaviour

Up to 3 heroes (4 with the pass) walk behind the player in a line; `Squad[1]` is the lead hero whose Ultimate charges and fires. They keep 2 studs apart. Each plays its archetype attack on the nearest column every 0.8 s. **These attacks are visual only:** a hero's damage is already counted in the swing formula as its hero bonus ([02](02-combat-math.md)), so the server runs no separate hero loop and the simulator matches the game. The lead hero's Ultimate charges by 1% per column cut. At 100% the Skill button glows, and tapping it fires the Ultimate.

## Auto-Delve (decided in round 2: 5 of 7 reviewers for free, 1 for a battery, 1 against)

**Decision:** unlocked free after the zone 1 boss. It can be switched on or off only in the hub, from a toggle at the top of the Upgrades panel, shown once unlocked (not a combat button). While Auto is on, Move input is ignored; Jump, Skill and Recall still work. The server decides when to turn back: it sets Auto to `retreat` when `serverX` reaches the target or Spore falls to `1.2 × (serverX / 8 m/s) × SporeDrain(serverX)` (the walk home with a margin, as in the simulator); the client autopilot only walks right, walks left on `retreat`, and jumps on `Hazard` warnings. The `AutoDelve` remote works only in the hub (`Economy` checks the unlock and calls `Lane.setAutoDelve`). After a normal retreat, the bank sets Auto back to `on` and the next run starts; Auto goes `off` only on running out of Spore, after a hazard-forced retreat (bank, then off), after a completed manual Recall, on Mega-Pod entry, or by the toggle. While on, the client's autopilot holds Move right to `max(10 m, 80% of best depth this life)`, then walks home with a 1.2× Spore safety margin, banks and repeats. Cuts go through the normal `CutBatch` checks; the server pays **50% [TUNE]** of the coins and **no** playtime Gems while the flag is set. Auto skips bosses, Ultimates, pods and regrown columns (the client sends no regrown-column cuts, and the server skips them while Auto is on). The autopilot times each jump from the warning's `x` and `atUtc`: it predicts when the wave (spawned 15 m ahead, rolling at 12 m/s) meets the player and jumps 0.35 s before that (`autopilot_jump_lead_s`); a jump at the warning itself would land before the wave arrives. It never jumps under hanging thorns: if a wave would reach it there, it stops 1.5 m short of the thorn and jumps the wave there; while retreating it mirrors every rule. If a hazard still hits twice in one run, the server sets Auto to `retreat` (sent in `State`): the autopilot walks home and banks, then Auto is off (`Lane` remembers the reason as `autoForceOff`). Playtime Gems (4/min) are paid only while Auto is off and, in the last 60 s, the server accepted a cut (Mega-Pod cuts count) or `serverX` changed by at least 1 m while above 0 (hub pacing does not count; `Lane.getLastActiveUtc`). `Economy` keeps a per-player count of such active seconds while Auto is off and pays 4 Gems each time it reaches 60. Entering the Mega-Pod portal turns Auto off. `AutoDelveUnlocked` survives Rebirth.
**Why:** APL players expect Auto, and Mega-Pod events need players online. Ranking ignores playtime past 60 min a day, so AFK time doesn't help ranking but doesn't hurt it either. Half-rate earnings keep active play the best way to progress (this answers APL's "AFK slop" complaint).
**Counter-argument kept on record:** zoom-out said Auto weakens our "active control" difference. The 50% rate is our answer. Telemetry tags every run `is_auto` so the split can be measured.

The hub (x from −15 m to 0) has no 3D shop pads: menus are the HUD buttons only. An invisible wall stands at x = −15 m, and the Mega-Pod portal is one part at x = −10 m (dim when idle, glowing with a timer while the event runs).

## Server event: Mega-Pod (every 15 min **[TUNE]**)

A shared lane opens from a portal in the hub (x = −10 m) for 90 s; entering puts the player at its start (x = 0.5 m, in front of column 1, z = 40; the entry grace stops the x ≤ 0 exit from firing at once). It sits 40 studs behind the personal lanes (the character's `PlaneConstraint` uses an attachment on an anchored world part; the portal moves that attachment and the character to z = 40, and back on exit), so it never overlaps them; inside it, `Lane` marks the player `inMegaPod`, which stops personal Spore drain, hazards, banking, Recall, Slam and Ultimates, and the personal-lane movement limit (the Mega-Pod lane limits x to 0–61 m instead). When the event ends or the player leaves, the server puts them back at the hub spawn (x = −5 m, z = 0) and resets WalkSpeed to 32; players already delving see a timer in the top bar and can walk back to join (nobody is pulled out of a run). The 60 m lane has 60 columns that each need **2–6 hits** (the number of players who made a valid cut in the last 5 s when the column is first hit, clamped to 2–6; 1 when only one has, so small groups can still finish in 90 s: 120 hits at 2 swings/s is 60 s plus about 18 s of walking, and a solo player needs 60 hits, about 48 s in all) whatever the damage (one hit per swing on the front column only: no cut width, Slam or Ultimate), so a new player and a Rebirth 5 player help equally. Spore does not drain in this lane, and swings use the same token bucket. The pod sits at 61 m (Mega-Pod column i spans x from i to i + 1 m, so the start at 0.5 m is open ground): whoever first comes within 1.5 m of it carries it (the server assigns the carrier; no button) (WalkSpeed 22.4, 30% slower); a dropped pod cannot be re-grabbed by the same player for 3 s. If the carrier gets less than 2 m closer to the hub in any 5 s (standing still or walking away included), leaves or disconnects, the pod drops and anyone can pick it up. When the 90 s end, everyone in the lane returns to the hub. The server owns the shared lane and sends `MegaPodState` to everyone at 5 Hz.
Reward if the pod reaches the hub in time, for every player still in the server who cut at least 1 column or carried for 5 s in total during the event (even if they left the lane): 20 Gems, 2 Trait Scrolls and 5 min of +25% server luck (small enough that the 199 R$ Server Luck product still sells). If the timer ends first, nobody gets anything. Every player gets the same reward, so there is nothing to steal.
