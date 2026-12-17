# 02 · Combat and Scaling Math

Part of the [GDD master](00-master.md). Source of every value: `tools/economy.json`. Never type a number here without changing that file and rerunning `python tools/econ_sim.py 30 10`.

## Damage per swing

```
SwingDamage = BladeBase(L) × TierMult(zonesCleared) × (1 + Σ HeroBonus_i) × (1 + 0.5 × Rebirths) × Crit
BladeBase(L) = 20 × 1.148^L                  L = Blade levels owned
TierMult     = per-zone column in Zones.luau: 1 before any boss, 7 after zone 1, 49 after zone 2 (V1);
               zones 3+ get their value from the simulator before they ship [TUNE]
HeroBonus_i  = RarityBonus × Shiny × (1 + 0.25 × Stars) × TraitMult      (one squad hero; mods never touch the base 1)
RarityBonus  = Rare 0.10, Epic 0.30, Legendary 0.80, Mythic 2.0, Secret 6.0
Shiny        = 1.5 if shiny, else 1;  Stars = Awakening stars 0–5;  TraitMult = 1.0–3.0 (see 03)
Crit         = 5% chance of ×2 (expected ×1.05)
Swings/s     = 2 × (1 + 0.05 × SpeedLevel), SpeedLevel ≤ 20
Cut width    = 1 + floor(L / 5) columns, max 6 (every 5th blade level is visible)
Slam         = 3 × SwingDamage on every column within 6 studs; ×3 more on a boss weak point
```

Each swing hits up to `Cut width` columns. A boss is a wall of 80 columns' worth of HP and takes the full cut width, as in the simulator. Squad heroes' 0.8 s attacks are visual; their damage is the `HeroBonus` term.

Basis: the additive squad bonus copies Pet Simulator 99's `X × (1 + Y + Z)`. Exponential HP against multiplicative damage is the Clicker Heroes structure (`10 × 1.55^level`, then ×1.145 per level).

## Vines and bosses

```
ColumnHP(d)    = 60 × 1.091^d
ColumnCoins(d) = 15 × 1.0745^d × (1 + d / 25)
BossHP(zone)   = 80 × ColumnHP(100 × zone)
SporeDrain(d)  = 1 + d / 40 per second                   (× Zones.luau DrainMult, 1.0 in zones 1–2)
SporeCap       = (25 + 4 × Lungs) × DeepLungs(1.5 with the pass)  seconds
CoinsPaid      = ColumnCoins(d) × (1 + 0.5 × Rebirths) × Coins2x(2 with the pass) × (1 + 0.10 × friends in server, max +0.30)
Regrown column = 0.25 × ColumnHP(d) and 0.50 × ColumnCoins(d)
```

The friend bonus is not in the simulator yet (it only speeds players up).

Coins grow more slowly than HP (1.0745 against 1.091 per metre). Going deeper therefore pays more per column, but it takes more upgrades. The `1 + d/25` term is the risk-reward bonus that makes the last few metres worth the risk.

## Ultimates (`economy.json` → `ultimate`)

The lead hero's Ultimate charges 1% per column cut (100 cuts; regrown columns count). Charge is kept through Recall and banking, and reset by Rebirth. Damage = template multiplier × rarity multiplier × SwingDamage, applied once to every column in range (a boss in range takes it × cut width, like a swing).

| Template | Effect | Heroes |
|---|---|---|
| slash | 4× on all columns within 12 m ahead | Kenta, Hayate |
| projectile | 4× on all columns within 20 m ahead | Yuki |
| dash | moves the player 10 m forward (stops at a boss wall), 3× on every column passed; the server moves `maxX` by the same distance | Ryo; Rootking Eon dashes 40 m (the whole visible lane) |
| field | 5 s of ×2 SwingDamage; Spore keeps draining | Mira, Shin, Sora |

Rarity multiplier: Rare 1, Epic 1.5, Legendary 2, Mythic 3, Secret 5. Clones, ground pounds and stopped time are visual. Ultimates are not in the simulator yet; they only speed players up. **[TUNE]** all values.

## Bosses (`economy.json` → `boss`)

- The boss stands at the end of its zone (100 m, 200 m) as a wall the player cannot pass. Its HP is `BossHP(zone)`; swings, Slams and Ultimates hit it with cut width, as in the simulator. The client sends the boss as column index `-zone` in `CutBatch`.
- **Weak point:** opens for 2.5 s every 8 s (server clock, starting when the player first hits the boss), 4 studs up. One Slam per window that lands within reach while it is open deals `Slam × 3` = 9× SwingDamage. The server checks the window, Freefall state and position.
- Boss HP resets when the player leaves (bank, Recall, out of Spore). Running out of Spore during the fight is a normal out-of-Spore loss.
- On a kill: the Blade Tier multiplier applies at once, and the lane continues into the next zone. The player can keep going if Spore remains (the simulator walks home after the boss; a real player choosing to stay is faster).

## Hazards and pods (server-timed; `economy.json` → `hazards`, `pods`)

The server seeds each delve and owns the hazard clock; the client draws what the server schedules.

| Thing | Rule | Hit check on the server |
|---|---|---|
| Thorn wave (from 40 m) | every 6–9 s, rolls at 12 m/s, 2.5 studs high, warned 0.8 s before; a hit costs 4 s of Spore | at the moment the wave reaches the player, the Humanoid must be Jumping or Freefall at some point in a 0.3 s window, else it is a hit (no client report needed) |
| Hanging thorns (zone 2) | one every 18 m, 7 studs high; touching it costs 4 s of Spore | the character's height is above 6 studs while within 1 m of the thorn's x |
| Aerial Gem pod | one per 15 m from 10 m, 4 studs high; Gems = 5 + 1 per 20 m of depth, max 15 | `CollectPod {index}`: once per pod per delve, within 6 studs of `maxX`, while airborne |

Client physics can be spoofed, so a cheater can avoid hazards or reach pods more easily. The stakes are 4 s of Spore and at most 15 Gems per pod, which is accepted. Damage and coins stay fully server-checked.

## Big numbers

- Suffixes: K, M, B, T, Qa, Qi, Sx, Sp, Oc, No, De (the community ladder used on Roblox, from a DevForum number-formatter post).
- Storage: Luau doubles (exact integers up to 2^53 ≈ 9 Qa; maximum 1.79e308). All costs are stored at 3 significant digits (`round3`), so the price shown is exactly the price charged. This fixes GrassChopper's "exact amount fails" bug. V1 tops out around 1e18; the Rebirth cost passes 2^53 at Rebirth 7 (1.56e17), which is safe because every cost is a 3-significant-digit number and comparisons use `>=`. BigNum modules (InfiniteMath, EternityNum) are needed only past ~1e300; not needed in V1.
- Display: `1.25T` (3 significant digits); the full number appears on long press.

## Server checks (anti-exploit)

The server keeps each player's vine HP in a Luau table (no Instances). Characters are owned by the client, so the server does not trust the reported position. It keeps its own `maxX`, which may advance by at most `8 m/s × dt × 1.15` per heartbeat (an Ultimate dash adds its own distance) and is clamped to the reported position.

The client sends cut batches at most 5 times a second, each a list of column indices. The server then:
- **drops** (silently) any index beyond `maxX + reach + 4 studs` **[TUNE]**, and all cuts while Spore is 0;
- spends swings from a **token bucket** refilled at `swings/s`, holding at most 2 s of swings; cuts beyond the bucket are dropped. A cheater gains no damage at any packet rate, and a lagging phone that sends a burst is never punished.
- **kicks** only for input that lag cannot explain: more than 10 batches in 10 s with indices beyond `maxX + reach + 20` **[TUNE]**.

`Slam` sends the player's x; the server accepts it only in Freefall, at least 1 s after the last Slam, and within `maxX + 4`. `Summon` count is clamped to 1 or 10. Every drop and kick is logged as `cut_reject` with a reason.

## Simulator self-checks (`python tools/econ_sim.py --test`)

- At luck 1, 5, 10 and 50, summon odds sum to exactly 1 and none are negative.
- `round3(123456) = 124000`, and the formatter prints `1.5e12` as `1.5T`.
