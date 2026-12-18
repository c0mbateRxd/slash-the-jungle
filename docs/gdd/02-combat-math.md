# 02 · Combat and Scaling Math

Part of the [GDD master](00-master.md). Source of every value: `tools/economy.json`. Never type a number here without changing that file and rerunning `python tools/econ_sim.py 30 10`.

## Damage per swing

```
SwingDamage = BladeBase(L) × TierMult(zonesCleared) × (1 + Σ HeroBonus_i) × (1 + 0.5 × Rebirths) × Field (1 + rarity multiplier while a field Ultimate runs, else 1) × Crit
BladeBase(L) = 20 × 1.148^L                  L = Blade levels owned
TierMult     = product of Economy.json zones[i].tier_mult over the zones cleared this life: 1, then 7, then 49 (V1);
               zones 3+ get their step from the simulator before they ship [TUNE]
HeroBonus_i  = RarityBonus × Shiny × (1 + 0.25 × Stars) × TraitMult      (one squad hero; mods never touch the base 1)
RarityBonus  = Rare 0.10, Epic 0.30, Legendary 0.80, Mythic 2.0, Secret 6.0
Shiny        = 1.5 if shiny, else 1;  Stars = Awakening stars 0–5;  TraitMult = 1.0–3.0 (see 03)
Crit         = 5% chance of ×2 (expected ×1.05)
Swings/s     = 2 × (1 + 0.05 × SpeedLevel), SpeedLevel ≤ 20
Cut width    = 1 + floor(L / 5) columns, max 6 (every 5th blade level is visible)
Slam         = 3 × SwingDamage on every column within 1 m either side (8 studs wide); 9× once on an open boss weak point
```

Each swing hits up to `Cut width` columns. A boss is a wall of 80 columns' worth of HP and takes the full cut width, as in the simulator. Squad heroes' 0.8 s attacks are visual; their damage is the `HeroBonus` term.

Basis: the additive squad bonus copies Pet Simulator 99's `X × (1 + Y + Z)`. Exponential HP against multiplicative damage is the Clicker Heroes structure (`10 × 1.55^level`, then ×1.145 per level).

## Vines and bosses

```
ColumnHP(d)    = 60 × 1.091^d
ColumnCoins(d) = 15 × 1.0745^d × (1 + d / 25)
BossHP(zone)   = 80 × ColumnHP(100 × zone)   (d = 100 × zone, as in the simulator; in `Formulas` that is 80 × `columnHp(100 × zone + 1)`)
SporeDrain(d)  = (1 + d / 40) × zones[i].drain_mult per second, only while x > 0 (Spore refills instantly in the hub)
SporeCap       = (25 + 4 × Lungs) × DeepLungs(1.5 with the pass)  seconds
CoinsPaid      = (added to the bag at each kill, with the multipliers of that moment) ColumnCoins(d) × (1 + 0.5 × Rebirths) × Coins2x(2 with the pass) × (1 + 0.10 × friends in server, max +0.30) × yieldMult (events) × AutoDelve (0.5 while on) × RestrictedVip (1.25 for a VIP owner in a restricted market, `vip.restricted_coin_mult`; bag coins only, not Dojo)
Regrown column = regrow_hp (0.25) × ColumnHP(d) and regrow_hp × regrow_coin (0.25 × 2 = 0.50) × ColumnCoins(d)
```

The friend bonus is not in the simulator yet (it only speeds players up).

Coins grow more slowly than HP (1.0745 against 1.091 per metre). Going deeper therefore pays more per column, but it takes more upgrades. The `1 + d/25` term is the risk-reward bonus that makes the last few metres worth the risk.

## Ultimates (`economy.json` → `ultimate`)

The lead hero's Ultimate charges 1% per column cut (100 cuts; regrown columns count). Charge is kept through Recall, banking and squad changes, and reset by Rebirth; it grows only while the squad has a lead hero, Ultimate hits give no charge, Slam column cuts charge 1% each like swings, only swings roll Crit (Slams and Ultimates never crit), and an Ultimate is rejected in the hub (`serverX` ≤ 0). Damage = template multiplier × rarity multiplier × SwingDamage, applied once to every column in range: from the first living column at or ahead of `serverX − 2 m` up to column `floor(serverX + range)`, stopping at a living boss wall; if the wall is within range the boss takes it × cut width, like a swing.

| Template | Effect | Heroes |
|---|---|---|
| slash | 4× on all columns within 12 m ahead | Kenta, Hayate, Mirelle |
| projectile | 4× on all columns within 20 m ahead | Yuki, Kaida |
| dash | moves the player up to 10 m forward, dealing 3 × rarity multiplier × SwingDamage (Ryo 4.5×, Rootking Eon 15×) to each column in order and stopping at the front edge (x = j − 1) of the first column j that survives, but never behind where it started, or at a boss wall (a living boss there takes that damage × cut width once through `Lane.damageBoss`, so a kill pays like any boss kill (all Ultimates hit bosses this way)); the server moves `serverX` and the character's CFrame there, and hazards cannot hit the player during the 0.5 s dash grace | Ryo, Juro; Rootking Eon dashes 15 m (about the visible lane) |
| field | for 5 s, SwingDamage includes the Field factor (1 + rarity multiplier) once: Rare 2×, Epic 2.5×, Legendary 3×, Mythic 4×, Secret 6×; Spore keeps draining | Mira, Shin, Sora |

Rarity multiplier: Rare 1, Epic 1.5, Legendary 2, Mythic 3, Secret 5. Firing a field while one is active restarts its 5 s (no stacking). Hits on a boss charge 1% per swing or Slam. Casting an Ultimate sets the charge to 0. Mega-Pod cuts give no charge. `fieldUntil` is cleared on every hub return. `Lane.setField(player, fieldMult, seconds)` stores the caster's multiplier, so a squad change during the 5 s does not change it. Clones, ground pounds and stopped time are visual. Ultimates are not in the simulator yet; they only speed players up. **[TUNE]** all values.

## Bosses (`economy.json` → `boss`)

- The boss stands at the end of its zone (100 m, 200 m) as a wall the player cannot pass. Its HP is `BossHP(zone)`; swings and Ultimates hit it with cut width, as in the simulator; Slams never use cut width (3× while the weak point is closed, 9× once per open window). The client sends the boss as column index `-zone` in `CutBatch`.
- **Weak point:** opens for 2.5 s every 8 s (server clock in `Lane`, next to boss HP: `Lane.damageBoss` sets `weakStartUtc` = now on the first hit of any kind, and `lastWeakWindow` makes the 9× Slam count once per window), 4 studs up (visual only: the server checks the window, not height). A Slam while it is closed deals the normal 3× to the boss. Boss HP and the weak-point clock reset together. Thorn waves pause while `serverX` is within 3 m of a living boss, and waves already rolling are removed. One Slam per window that passes the boss rule of the server checks while it is open deals `Slam × 3` = 9× SwingDamage, once (cut width does not apply to Slams). The server checks the window, Freefall state and position.
- Boss HP is set on the first hit and resets when the player leaves: bank, Recall, out of Spore, or `serverX` more than 10 m before the boss; the reset sends `LaneDelta {index = −zone, hpFraction = 1}` and sets `weakStartUtc` to 0 (a boss kill does too).
- `onCutBatch` first rewrites an entry for column `100 × (ZoneCleared + 1)` that is already dead to the boss index (only while `ZoneCleared` < the number of zones; past the last boss, columns 300, 400… are plain vines), then runs the boss rule, then the living-column advance. Thorn waves are warned only while `serverX` ≥ 40 m and not within 3 m of a living boss; a wave already rolling keeps going. A Slam on a boss also needs its own x ≥ zone × 100 − 3 m. After `Rebirth`, a Lungs purchase or a Deep Lungs grant, `Lane.syncSpore(player)` sets Spore to the new cap while the player is in the hub. `dash` kills go through the same `killColumn` as `CutBatch` (coins, regrowth; `BestDepth` and `runMaxX` come only from `floor(serverX)`, never from a killed column's index). The client sends its batch every 0.25 s. A killed boss stays dead until Rebirth (`ZoneCleared`). Running out of Spore during the fight is a normal out-of-Spore loss.
- On a kill (a boss pays no Coins, as in the simulator; its reward is the Blade Tier, first-kill Gems and Trait Scrolls): the Blade Tier multiplier applies at once, and the lane continues into the next zone (zone 2's first column is index 101). After the zone 2 boss, V1's lane continues without end under zone 2's rules (as in the simulator) until zone 3 ships. In code: `zoneAt(i)` takes the 1-based column index, `clamp(ceil(max(i, 1) / 100), 1, #zones)` (columns 1–100 are zone 1, column 101 is zone 2; on depth d that is `floor(d / 100) + 1`, as in the simulator; `Parity.json` checks d = 99, 100, 101); when `ZoneCleared ≥ #zones` there is no boss wall. The player can keep going if Spore remains (the simulator walks home after the boss; a real player choosing to stay is faster).

## Hazards and pods (server-timed; `economy.json` → `hazards`, `pods`)

The server owns the hazard clock; pods and hanging thorns sit at fixed positions, and thorn waves are announced by `Hazard` warnings. Each thorn wave and each hanging thorn can hit a player at most once per delve, and hazards cannot hit during a dash grace.

| Thing | Rule | Hit check on the server |
|---|---|---|
| Thorn wave (from 40 m) | every 6–9 s; waves are cleared on every hub return; the server sends a `Hazard` warning 0.8 s before the wave spawns 15 m ahead of `serverX`; the server moves the wave by 12 m/s × dt each heartbeat and removes it at x ≤ 0; it rolls toward the player at 12 m/s, 2.5 studs high; a hit costs 4 s of Spore | at the moment the wave reaches the player, the Humanoid must have been Jumping or Freefall at some point in the 0.45 s before it (`lastAirborne` ≥ now − 0.45 s **[TUNE]** (set from `Humanoid.StateChanged` on Jumping or Freefall; a hit checks `isAirborne or now − lastAirborne ≤ 0.45`; wide enough for 200 ms mobile ping)), else it is a hit (no client report needed) |
| Hanging thorns (zone 2) | one every 20 m from 112 m (112, 132, 152, 172, 192, then 212, 232… for as far as the lane goes; never on a pod at 10 + 15k m or within 8 m of the boss), 7 studs high; touching it costs 4 s of Spore | the `HumanoidRootPart` is more than 5 studs above the ground (y = 0; standing ≈ 3, jump height 7.2) while `serverX` is within 1 m of the thorn's x |
| Aerial Gem pod | one per 15 m from 10 m (pod `index` k ≥ 1 sits at x = 10 + 15 × (k − 1)); 4 studs high; Gems = min(15, 5 + floor(x / 20)) with x the pod's position in metres | `CollectPod {index}`: not while `inMegaPod`; once per pod per delve, within 1.5 m of `serverX`, while airborne (Humanoid state Jumping or Freefall, as for Slam) |

Client physics can be spoofed, so a cheater can avoid hazards or reach pods more easily. The stakes are 4 s of Spore and at most 15 Gems per pod, which is accepted. Damage and coins stay fully server-checked.

## Big numbers

- Suffixes: K, M, B, T, Qa, Qi, Sx, Sp, Oc, No, De (the community ladder used on Roblox, from a DevForum number-formatter post).
- Storage: Luau doubles (exact integers up to 2^53 ≈ 9 Qa; maximum 1.79e308). All costs are stored at 3 significant digits (`round3`), so the price shown is exactly the price charged. This fixes GrassChopper's "exact amount fails" bug. V1 tops out around 1e18; the Rebirth cost passes 2^53 at Rebirth 6 (1.9e11 × 7^6 = 2.24e16), which is safe because every cost is a 3-significant-digit number and comparisons use `>=`. BigNum modules (InfiniteMath, EternityNum) are needed only past ~1e300; not needed in V1.
- Display: `1.25T` (3 significant digits); the full number appears on long press.

## Units

All x distances are metres: 1 vine column = 1 m = 4 studs (`economy.json` → `units`; Roblox's own scale is 1 stud ≈ 0.28 m, rounded here for simple numbers). Heights are studs. Walking 8 m/s = `Humanoid.WalkSpeed` 32. The hub is x ∈ [−15 m, 0]; players spawn at −5 m. Column index i (1, 2, …) covers x from i − 1 to i m; zone z holds columns 100(z − 1) + 1 to 100z and its boss stands at x = 100z (the simulator's column d is index d + 1; `Formulas` takes the index i and uses d = i − 1 for `ColumnHP` and `ColumnCoins`). Every player's lane uses the same coordinates; each client hides other players while they are at x > 0 outside the Mega-Pod lane, and characters never collide with each other (collision group). Server size: 12 players.

## Server checks (anti-exploit)

The server keeps each player's vine HP in a Luau table (no Instances). Characters are owned by the client, so the server does not trust the reported position. Each heartbeat it moves its own **`serverX`** toward `HumanoidRootPart.Position.X` (converted to metres) by at most `8 m/s × 1.15 × dt`, in either direction, and clamps it:
- **vines block the way forward:** when moving right, never more than 2 m past the first living column at or ahead of `serverX` (the client moves one invisible anchored barrier part to the front living column; the vine parts themselves never collide, GDD 15 rule 7). Regrown columns behind the player never pull `serverX` back and do not block a retreat;
- not past the next living boss (`(ZoneCleared + 1) × 100 m`; no wall once every V1 zone is cleared), and not below the hub start (−15 m);
- an Ultimate dash moves `serverX` (and `recentMaxX`, keeping the character's height and z) at once to where the dash stopped (the front edge of the first surviving column, the boss wall, or the full dash distance), and for 0.5 s (`dash_grace_s`) the heartbeat does not pull it back;
- **teleports:** on bank, Recall, out of Spore and Mega-Pod exit the server sets the character's CFrame to the hub spawn and sets `serverX`, `recentMinX` and `recentMaxX` to −5 m; until the reported position is within 2 m of the target (at most 2 s, `teleport_grace_max_s`) reported positions above 0 are ignored, so the old position cannot pull the player back into the lane. A character reset or death (`CharacterAdded` while `inLane`) counts as running out of Spore; in the Mega-Pod lane it counts as leaving the event. **Mega-Pod entry** sets `serverX`, `recentMinX` and `recentMaxX` to 0.5 m and, under the same arrival rule, ignores reported positions ≤ 0 and does not run the x ≤ 0 exit check;
- while `inMegaPod`, the same rule uses the Mega-Pod lane's columns instead: x stays in 0–61 m and at most 2 m past its first living column (`MegaPod` passes that column's x through `Lane.setMegaPod(player, on, frontX)` whenever it changes, so `Lane` never requires `MegaPod`). While the player carries the pod (`Lane.setCarrier(player, true)`), `Lane` sets WalkSpeed 22.4 and steps `serverX` by at most 5.6 m/s × 1.15 × dt; dropping the pod restores 32 and 8 m/s. `MegaPod` reads the carrier's position only through `Lane.getServerX`;

The vine tables `hp`, `regrowAt` and `regrown` are cleared on every return to the hub, so each delve starts with full vines (as in the simulator). Every killed column j gets `regrowAt[j]` = server time + 20 s, and `LaneDelta` sends that time with the kill, so `LaneView` shows the regrowth at the same moment (`Workspace:GetServerTimeNow()`). Regrowth is checked lazily: the first time a cut or the forward clamp looks at a column whose `regrowAt` has passed, the server makes it regrown once (`hp` = 0.25 × ColumnHP, `regrown` = true, `regrowAt` cleared), so later hits damage it normally and nothing scans the table each heartbeat. No vine part collides, and the barrier only sits at the front living column ahead, so regrown vines never block a retreat.

It also keeps **`recentMaxX`** and **`recentMinX`**, the largest and smallest `serverX` of the last 0.5 s, so cuts sent just before a turn-around are not lost to lag. Hazards, pods, Recall and the hub check use `serverX`.

`CutBatch` carries one entry per swing: the index of the front column that swing hit. The client sends a batch at most 5 times a second; the server drops batches beyond 5 a second and entries beyond 8 in one batch. Crit rolls once per swing and applies to every column that swing hits. The client also predicts kills with `Formulas` only to drop a column's collision at once; `LaneDelta` corrects it. If the character drifts more than 6 m from `serverX` outside a grace, the server moves it back to `serverX`. For each entry the server:
- spends 1 token from a **token bucket** (`Lane.consumeSwingToken`) refilled at `swings/s` and holding at most 2 s of swings; with no token, the entry is dropped;
- drops every entry while Spore is 0;
- drops index 0;
- checks a **boss** entry (index < 0) first, and only by the boss rule: index `−zone` is accepted only if `zone = ZoneCleared + 1`, `recentMaxX ≥ zone × 100 − 3 m`, column `100 × zone` is dead, and `zone` ≤ the number of zones; it takes SwingDamage × cut width;
- **drops** (silently) a column entry (index ≥ 1) outside `[recentMinX − 3 m, recentMaxX + 3 m]` (reach 2 m + `reach_slack_m`), or beyond the next living boss (index > 100 × (ZoneCleared + 1) while `ZoneCleared < #zones`); while Auto-Delve is not `off` (`on` or `retreat`), regrown columns are skipped; every entry is dropped while `inMegaPod` (Mega-Pod cuts use `MegaPodAction`);
- if the sent column is already dead (the client had not yet seen the kill), the swing moves on to the first living column up to `serverX + 2 m`, so lag never wastes a token;
- a column index hits `cut width` columns `[index, index + width − 1]`, stopping before a boss; a column with no HP is skipped; every column it kills regrows 20 s later (`regrowAt`).

`LaneDelta` returns each hit column's damage and crit flag, so the client's damage numbers match the server. A cheater gains no damage at any packet rate, and a lagging phone that sends a burst is never punished. The server **kicks** only for input that lag cannot explain: more than 10 batches in 10 s with indices beyond `recentMaxX + kick_slack_m (5 m)` **[TUNE]**.

`Slam` sends the player's x; the server accepts it only while `serverX` > 0, Spore > 0 (the same holds for `Ultimate`), and while the Humanoid is Jumping or Freefall (the client adds a downward velocity of 60 studs/s), at least 1 s after the last Slam, and within 1 m of `serverX`; it hits every column overlapping [x − 1 m, x + 1 m] (8 studs wide), and also the boss if it passes the boss rule above. `Summon` count must be 1 or 10, and the player must hold 50 × count of the currency, or the request is rejected. Every drop and kick is counted as `cut_reject` (telemetry at most once per 10 s per player).

## Simulator self-checks (`python tools/econ_sim.py --test`)

- At luck 1, 5, 10 and 50, summon odds sum to exactly 1 and none are negative.
- `round3(123456) = 124000`, and the formatter prints `1.5e12` as `1.5T`.
