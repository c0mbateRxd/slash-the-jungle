# 17 · Animation and Game Feel

Part of the [GDD master](00-master.md). Sources: [animation-2026-12.md](../research/animation-2026-12.md), [game-feel-2026-12.md](../research/game-feel-2026-12.md). Gameplay numbers live in `src/shared/Config/Economy.json`; visual FX tunables live under `Theme.fx` in `src/client/Theme.luau`.

## M2 vs M3 split

| Milestone | Scope |
|---|---|
| **M2 (Combat & juice)** | Player auto-swing animation, Part blade + `Trail` scaling, cut hit-stop, `Camera.luau` shake, `Settings.shake` (`ReducedMotionEnabled`), pooled cut particles, pooled loot orbs, pooled `BillboardGui` damage numbers, Slam hit-stop. |
| **M3 (Squad & hub)** | 7-Part chibi squad rigs (`AnimationController` + `Animator`), 3 shared clips (`Idle`, `Run`, `Slash`) with `Motor6D.C0` fallback, `0.8 s` visual attacks, `Settings.hideOtherHeroes`, Ultimate template VFX. |

## Player swing and blade visual

The client plays a swing as soon as a living vine column or boss enters `units.reach_m` (`2 m` / `8 studs`) in the direction of travel (`+x` while delving, `-x` on regrown columns while retreating; [01](01-core-loop.md)). Swing rate is `swing_base` (`2.0`/s) plus `swing_per_lvl` (`0.05`/s per Speed level, up to `speed_max = 20`). Because `CutBatch` flushes to the server every `cut_flush_s` (`0.25 s`, max `5`/s), the client triggers swing animation, particles, and sound locally on contact without waiting for the server reply.

- **Walk/swing blending:** Locomotion runs at `Enum.AnimationPriority.Movement` (`Idle` below `0.5` studs/s, `Walk` above `0.5`, `Run` above `8`; [research](https://devforum.roblox.com/t/walk-animation-blending-with-run/1244553)). Swings play at `Enum.AnimationPriority.Action` for `Theme.fx.swingDurationS` (`0.25 s` **[TUNE]**) and fade out via `AdjustWeight(0, fadeS)`. Combat tracks never use `Core`, which fights default locomotion ([research](https://devforum.roblox.com/t/default-animations-not-blending-in/1693139)).
- **Blade visual:** The player holds a Part blade welded to the right arm with a `Trail` attachment, not a Catalog `Accessory` (see overrides below). Every `width_every` (`5`) Blade levels, up to `8` steps across levels `1..40` (`width_max = 6`), the blade's neon glow grows longer and brighter ([12](12-art-style.md)).

## Hit-stop and camera shake

Both effects run purely on the client in `Camera.luau` and `Fx`, never touching server state or movement velocity.

- **Hit-stop:** A normal vine cut pauses the blade/vine visual tween for `Theme.fx.cutHitStopS` (`0.016 s`, 1 frame at 60 FPS **[TUNE]**; Nijman 2013 talk, https://www.youtube.com/watch?v=216_5nu4aVQ, exact ms UNVERIFIED). Slam uses `Theme.fx.slamHitStopS` (`0.040 s` **[TUNE]**, from [07](07-audio.md)).
- **Camera shake:** `Camera.luau` adds a sinusoidal XY offset (`CFrame.new(x, y, 0)`) to the Scriptable side camera (`camera.depth_studs = 24`, `camera.lead_studs = 6`). Normal cut: `Theme.fx.cutShakeStuds` (`0.35` studs **[TUNE]**) for `Theme.fx.cutShakeS` (`0.08 s` **[TUNE]**); crit: `Theme.fx.critShakeStuds` (`0.7` studs **[TUNE]**) for `Theme.fx.critShakeS` (`0.12 s` **[TUNE]**); boss Slam: `Theme.fx.slamShakeStuds` (`1.4` studs **[TUNE]**) for `Theme.fx.slamShakeS` (`0.18 s` **[TUNE]**). Amplitudes are ASSUMED starting points for a 24-stud side camera on a phone; tune in playtest.
- **Reduced motion (`Settings.shake`):** `"auto"` follows `GuiService.ReducedMotionEnabled`; `false` (or `"auto"` when `ReducedMotionEnabled` is true) sets both hit-stop and camera shake to `0` ([06](06-ux-hud-offers.md)).
- **Other players' swings:** Broadcast over `UnreliableRemoteEvent` (payload ≤ `200` bytes **[TARGET]**; [15](15-optimization.md)) and skipped when `Settings.lowGfx` is active.

## Cut particles and loot orbs

All VFX parts and emitters are pre-warmed in `src/client/Pools.luau` and parked at `Pools.PARK_CF` (`0, -5000, 0`), never created or destroyed mid-run ([15](15-optimization.md)).

- **Cut particles:** Each pooled vine cluster holds a `ParticleEmitter` (`Rate = 0`, `CastShadow = false`, texture ≤ `256x256`) triggered with `Emit(n)` (https://create.roblox.com/docs/performance/particle-optimization). Normal cut: `Theme.fx.cutParticles` (`8` **[TUNE]**); crit: `Theme.fx.critParticles` (`18` **[TUNE]**). Total active emitters stay at or below `40` **[TARGET]** ([15](15-optimization.md)). When `Settings.lowGfx` is active, `Emit` is skipped.
- **Loot orbs:** On a vine kill, `Theme.fx.orbsPerKill` (`3` **[TUNE]**) pooled neon sphere Parts spawn in a `30°` arc at radius `Theme.fx.orbArcRadiusStuds` (`2.5` studs **[TUNE]**; https://www.gamedesign.gg/watch/juice-it-or-lose-it), bob briefly, then accelerate toward the player's root at `Theme.fx.orbAccelStudsS2` (`50` studs/s² **[TUNE]**). On reach, the orb parks at `PARK_CF` and triggers the combo-pitched coin blip ([07](07-audio.md)). Orbs are visual only; Coins are credited by the server on `CutBatch`.

## Damage text

- **Pool & constraints:** `24` pooled `BillboardGui` instances (`MaxDistance = 60` studs, `CastShadow = false`; [12](12-art-style.md), [15](15-optimization.md)). Use fixed `TextSize` (`Theme.fx.dmgTextPx = 18` **[TUNE]**) and `BuilderSans`; never enable `TextScaled` on moving damage numbers, as glyph atlas rebuilds spike mobile frame time (https://devforum.roblox.com/t/all-about-text-best-practices/1515743).
- **Motion & styling:** Each hit pops a number upward at `Theme.fx.dmgFloatStudsS` (`1.5` studs/s **[TUNE]**) over `Theme.fx.dmgLifeS` (`0.55 s` **[TUNE]**). Text size scales `+4%` per Blade level up to `+40%` ([12](12-art-style.md)). Normal hits use white/leaf-green; crits (`crit_chance = 0.05`, `crit_mult = 2.0`) use `Theme.colors.coins` (`#FFC83D`) at `1.35x` scale **[TUNE]**. If `Settings.dmgNumbers` is off, no damage `BillboardGui`s spawn.

## Squad follower animation (M3)

Up to `3` squad heroes (`4` with Extra Slot pass) follow `squad_spacing_studs` (`2` studs) behind the player in a line.

- **Rig & shared clips:** Each hero uses the 7-Part R6-style `Motor6D` chibi rig (`AnimationController` + `Animator`, no `Humanoid`, ≤ `20` Parts, `CastShadow = false`; [12](12-art-style.md), [15](15-optimization.md)). All heroes share `3` animation clips (`Idle`, `Run`, `Slash`) loaded once per rig `Animator` (https://create.roblox.com/docs/en-us/reference/engine/classes/AnimationController); if an animation asset ID is `0`, `Fx` falls back to a `Motor6D.C0` tween bob. Sharing `3` clips keeps `12 players x 4 rigs` within the `16.7 ms` phone frame budget (**ASSUMED** from research §8 measurements).
- **Attack cadence:** Every `squad_visual_attack_s` (`0.8 s`), each hero plays `Slash` toward the nearest column. Attacks are visual only; hero multipliers are already folded into the server's swing formula ([01](01-core-loop.md)).
- **Visibility toggles:** `Settings.hideOtherHeroes` and `Settings.lowGfx` hide other players' squad rigs and stop their `Animator` updates on the local client ([06](06-ux-hud-offers.md)).

## Tunable keys and GDD overrides

### Proposed `Theme.fx` keys

| Key | Default | Tag | Purpose |
|---|---|---|---|
| `swingDurationS` | `0.25` | `[TUNE]` | Action-priority swing clip length |
| `swingFadeS` | `0.08` | `[TUNE]` | `AdjustWeight` fade back to `Movement` |
| `cutHitStopS` | `0.016` | `[TUNE]` | Local visual pause on vine cut (1 frame at 60 FPS) |
| `slamHitStopS` | `0.040` | `[TUNE]` | Camera hit-stop on Slam ([07](07-audio.md)) |
| `cutShakeStuds` | `0.35` | `[TUNE]` | Normal cut camera XY shake amplitude |
| `critShakeStuds` | `0.7` | `[TUNE]` | Crit cut camera XY shake amplitude |
| `slamShakeStuds` | `1.4` | `[TUNE]` | Boss Slam camera XY shake amplitude |
| `cutShakeS` | `0.08` | `[TUNE]` | Normal cut shake duration |
| `critShakeS` | `0.12` | `[TUNE]` | Crit cut shake duration |
| `slamShakeS` | `0.18` | `[TUNE]` | Boss Slam shake duration |
| `cutParticles` | `8` | `[TUNE]` | `Emit(n)` count per normal vine cut |
| `critParticles` | `18` | `[TUNE]` | `Emit(n)` count per crit cut |
| `orbsPerKill` | `3` | `[TUNE]` | Pooled loot orbs spawned per vine kill |
| `orbArcRadiusStuds` | `2.5` | `[TUNE]` | Orb spawn arc radius from cut point |
| `orbAccelStudsS2` | `50` | `[TUNE]` | Orb magnet acceleration toward player |
| `dmgTextPx` | `18` | `[TUNE]` | Base `BillboardGui` fixed `TextSize` |
| `dmgFloatStudsS` | `1.5` | `[TUNE]` | Damage number upward float speed |
| `dmgLifeS` | `0.55` | `[TUNE]` | Damage number lifetime before parking |
| `critDmgScale` | `1.35` | `[TUNE]` | Scale multiplier on crit damage text |

### Where GDD rules override the research docs

| Topic | Research suggestion | Locked GDD rule kept |
|---|---|---|
| Auto-swing trigger & cooldown | `3.5` studs; `player_level * 0.5` s cooldown | `units.reach_m = 2` (`8` studs) in travel direction; `swing_base = 2.0`/s + Speed ([01](01-core-loop.md)) |
| Weapon attachment | `Accessory` with `MeshPart` (`R15Attachment`) | Welded Part blade + `Trail`; Catalog accessories break instancing ([12](12-art-style.md)) |
| Animation system | `AnimationGraph` + `AnimationConstraint` (AJU) | 7-Part `Motor6D` rig + `Animator` with `3` shared clips and `C0` fallback ([12](12-art-style.md)) |
| Crit chance | `10%` normal, `33%` boss enrage | `crit_chance = 0.05` (`5%`), `crit_mult = 2.0` (`Economy.json`) |
| Combo reset | `1.5 s` window | `1.2 s` without a pickup, `12`-step `+1` semitone rise ([07](07-audio.md)) |
| Damage GUI pool | `6` to `10` `BillboardGui`s | `24` pooled `BillboardGui`s, `MaxDistance = 60` studs ([12](12-art-style.md), [15](15-optimization.md)) |
| Particle emitter cap | `≤ 30` active particles, `3` emitters | `≤ 40` active emitters **[TARGET]** via `Emit(n)` ([15](15-optimization.md)) |
| Background parallax | `705x338` 2D UI sprite | `2` to `3` world-space 3D parallax layers, `CastShadow = false` ([12](12-art-style.md)) |
