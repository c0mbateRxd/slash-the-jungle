# 02 · Combat and Scaling Math

Part of the [GDD master](00-master.md). Source of every value: `tools/economy.json`. Never type a number here without changing that file and rerunning `python tools/econ_sim.py 30 10`.

## Damage per swing

```
SwingDamage = BladeBase(L) × BladeTier^(zonesCleared) × (1 + Σ squadBonus) × HeroMods × (1 + 0.5 × Rebirths) × Crit
BladeBase(L) = 20 × 1.148^L
BladeTier    = 7 per zone boss cleared this life (max 2 in V1)
squadBonus   = rarity bonus of each squad hero: Rare 0.10, Epic 0.30, Legendary 0.80, Mythic 2.0, Secret 6.0
HeroMods     = Shiny ×1.5 and the trait multiplier (see 03); both apply to that hero's bonus only
Crit         = 5% chance of ×2 (expected ×1.05)
Swings/s     = 2 × (1 + 0.05 × SpeedLevel), SpeedLevel ≤ 20
Cut width    = 1 + floor(L / 5) columns, max 6 (every 5th blade level is visible)
```

Basis: the additive squad bonus copies Pet Simulator 99's `X × (1 + Y + Z)`. Exponential HP against multiplicative damage is the Clicker Heroes structure (`10 × 1.55^level`, then ×1.145 per level).

## Vines and bosses

```
ColumnHP(d)    = 60 × 1.091^d
ColumnCoins(d) = 15 × 1.0745^d × (1 + d / 25)
BossHP(zone)   = 80 × ColumnHP(100 × zone)
SporeDrain(d)  = 1 + d / 40 per second
```

Coins grow more slowly than HP (1.0745 against 1.091 per metre). Going deeper therefore pays more per column, but it takes more upgrades. The `1 + d/25` term is the risk-reward bonus that makes the last few metres worth the risk.

## Big numbers

- Suffixes: K, M, B, T, Qa, Qi, Sx, Sp, Oc, No, De (the community ladder used on Roblox, from a DevForum number-formatter post).
- Storage: Luau doubles (exact integers up to 2^53 ≈ 9 Qa; maximum 1.79e308). All costs are stored at 3 significant digits (`round3`), so the price shown is exactly the price charged. This fixes GrassChopper's "exact amount fails" bug. V1 tops out around 1e18. BigNum modules (InfiniteMath, EternityNum) are needed only past ~1e300; not needed in V1.
- Display: `1.25T` (3 significant digits); the full number appears on long press.

## Server checks (anti-exploit)

The server keeps each player's vine HP in a Luau table (no Instances). The client sends cut batches at most 5 times a second, each a list of column indices. The server rejects a batch if:
- any index is more than reach + 4 studs **[TUNE]** from the server's copy of the player's position;
- the swing count exceeds `swings/s × elapsed × 1.1`.

Rejections are counted by reason. A player is kicked only above 10 rejections in 10 s, so lag does not get honest players kicked.

## Simulator self-checks (`python tools/econ_sim.py --test`)

- At luck 1, 5, 10 and 50, summon odds sum to exactly 1 and none are negative.
- `round3(123456) = 124000`, and the formatter prints `1.5e12` as `1.5T`.
