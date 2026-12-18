# 15 · Optimization rules and budgets

Phone first: a 2 GB Android phone at 60 FPS is the device every rule below protects. Sources: [roblox-perf-2026.md](../research/optimization/roblox-perf-2026.md) (Roblox Creator Docs, checked 18 Dec 2026) and [build-refs/perf.md](../research/build-refs/perf.md). The decisions already made in [09 · Performance](09-tech-architecture.md#performance) (pools, proxies, StreamingEnabled off) and [12](12-art-style.md) still stand; this file adds the full rule set and the budgets every milestone is measured against.

Each number is tagged as a documented limit (the Roblox page says it), **[TARGET]** (our goal, set below the documented limit) or UNVERIFIED (a community or worker claim that the docs page does not state).

## Budgets

Measured on a real phone (the Studio Device Emulator does not simulate memory or GPU speed), in the busiest scene: 12 players in the hub and lanes until M5, then a 12-player Mega-Pod.

| Metric | Our budget | Basis |
|---|---|---|
| Client frame time | ≤ 16.7 ms (60 FPS) on the test phone; never below 30 FPS on a 2 GB phone **[TARGET]** | Mobile clients cap at 60 FPS |
| Client memory | ≤ 800 MB **[TARGET]** | Low-memory crashes are common on phones under 2 GB (perf dashboard tracks them) |
| Draw calls | ≤ 300 in the lane, of which UI ≤ 150 **[TARGET]** | Roblox mobile guidance: under 1,000 |
| Parts in the lane | ≤ 500 **[TARGET]** (40 vine columns, Mega-Pod, rigs, boss, parallax) | no documented cap |
| Active particle emitters | ≤ 40 **[TARGET]**; bursts use `Emit(n)` on pooled emitters | each emitter costs about 1 draw call (UNVERIFIED) |
| Damage numbers | 24 pooled BillboardGuis, `MaxDistance` 60 studs | 09, 12 |
| Highlights | ≤ 12 (one per Shiny or Secret lead proxy) | a cap of 255 is UNVERIFIED; older docs said 31; 12 is under both |
| Network receive per client | ≤ 25 KB/s steady **[TARGET]** | ~50 KB/s is a common guideline (UNVERIFIED) |
| Unreliable remote payload | ≤ 200 bytes **[TARGET]** | the exact cap (900–1,000 bytes) is UNVERIFIED; 200 stays far under it |
| Server Heartbeat work | ≤ 8 ms of the 16.7 ms step **[TARGET]** | Server runs at 60 Hz |
| Join to first input | ≤ 10 s on 4G **[TARGET]** | FTUE (05): a slow join loses players before second 1 |

## Rules

### Rendering
1. `CastShadow = false` on vines, hero parts, props, VFX and parallax layers; only the boss and the hub archway cast shadows.
2. Lighting: `LightingStyle = Soft`, `PrioritizeLightingQuality = false`, set by hand in Studio (M1 Studio checklist), never from a script. Do not set `Lighting.Technology`, which is deprecated.
3. Textures sized to how big they appear: ≤ 256×256 for particles and beams, ≤ 512×512 for props. HUD icons go on one sprite sheet (`ImageRectOffset`, `ImageRectSize`).
4. Reuse the same mesh, texture and material on every vine and every hero rig, so memory holds one copy.
5. Avoid stacked transparent layers (fog, glow, particles on top of each other): overdraw heats phones and triggers thermal slowdown.
6. Low graphics mode (06) turns off particles, shadows and other players' accessories.

### Parts and physics
7. Every pooled or decorative part, vine clusters included: `Anchored = true`, `CanCollide = false`, `CanTouch = false`, `CanQuery = false`. Uncut vines block the player through one invisible anchored barrier part that the client moves to the front living column (02). The only colliding parts are the floor, walls, that barrier and the boss hitbox. Exception: in hero rigs only the root part is anchored; limbs joined by Motor6D stay unanchored so the Animator can move them (still no collide, touch or query).
8. Collision fidelity: `Box` for decorative meshes, `Hull` for chunky props; never `PreciseConvexDecomposition`.
9. Hero squad rigs use `AnimationController` + `Animator`, never a `Humanoid` (12).

### Pools and memory
10. No `Instance.new` or `Destroy` in hot loops for foliage, loot or damage text: use `src/client/Pools.luau` (CLAUDE.md). Park pooled parts by CFrame (09); leave them parented. That the docs require parking instead of reparenting is UNVERIFIED, but it avoids a reparent replication event and is already the decision.
11. Pre-allocate fixed arrays with `table.create(n)`; reuse scratch tables with `table.clear(t)`.
12. No closures or new tables inside `RenderStepped`, `PreRender` or `Heartbeat` handlers; cache services and functions as locals at the top of the module.

### UI
13. Closed panels use `ScreenGui.Enabled = false`, not moving them off screen.
14. Every `ScreenGui` uses `ZIndexBehavior = Sibling`.
15. The HUD updates when the `State` diff arrives, never every frame.
16. No `UIStroke` or nested `AutomaticSize` inside scrolling lists (hero list, shop). `TextScaled` with `UITextSizeConstraint` (minimum 16 px) only on variable-length labels such as localized text; never on damage numbers or animated text, which use a fixed `TextSize` (06).
17. Tweens run on the client only; the server never tweens a replicated part.

### Network
18. Remote rates as set in 09: `CutBatch` ≤ 5 per second, `LaneDelta` ≤ 5 Hz, `State` diffs ≤ 10 Hz.
19. `UnreliableRemoteEvent` only for cosmetic broadcasts that can be lost (other players' swing VFX); never for cuts, summons or currency.
20. Small replicated values (`LeadHeroId`, `Rebirths`, `IsVip`) are Player attributes, changed at most a few times a minute.

### Luau
21. `--!native` only on math-heavy modules (`Formulas.luau`, `Lane.luau`), and only after the profiler shows they matter. It speeds up servers and Android, and costs memory.
22. Use the `task` library (`task.wait`, `task.spawn`, `task.delay`); never the old `wait()`, `spawn()` or `delay()`. Selene 0.33 with `std = "roblox"` does not flag them (tested 18 Dec 2026), so the worker check also runs `grep -rnE "(^|[^.:[:alnum:]_])(wait|spawn|delay)\(" src` and expects no output.

### Loading
23. `ReplicatedFirst` holds only the loading screen and its script. Preload only the HUD icons and the hub and zone 1 textures with `ContentProvider:PreloadAsync` and a 5 s timeout; never pass `game:GetDescendants()`.

### Saving
24. ProfileStore does the saving; on shutdown its own `BindToClose` handling releases every profile within Roblox's 30 s limit. The `BindToClose` that Bootstrap binds (09) must not save profiles itself; a second save loop would race ProfileStore's.

## How to measure

| Tool | What to read |
|---|---|
| MicroProfiler (Ctrl+F6; on a phone via the IP and port it shows) | frame time; wrap hot code in `debug.profilebegin("Lane")` / `debug.profileend()` so it shows up by name |
| Developer Console (F9) | Memory tab (PlaceMemory, Luau heap), Network tab, server and client logs |
| `Stats` service in a debug script | `DataReceiveKbps`, `HeartbeatTimeMs`, `InstanceCount` |
| Creator Hub performance dashboard | live FPS and crash rate by device after launch |
| `Chrrxs/robloxstudio-mcp`, only if the built-in Studio MCP cannot do it ([skills](../process/skills.md)) | scripted 12-player playtests and MicroProfiler captures |

## When each check runs

| Milestone | Check |
|---|---|
| M1 | Lane at 60 FPS on the test phone with 40 vine columns; frame time ≤ 16.7 ms in MicroProfiler |
| M2 | Combat VFX and damage numbers within the particle, BillboardGui and draw-call budgets |
| M3 | 12 players in the hub plus the local squad in its own lane: every budget in the table above, on a real phone |
| M4 | Join time ≤ 10 s on 4G; client memory ≤ 800 MB after a 30-minute session (no growth means no leak) |
| M5 | 12-player Mega-Pod stress test on a real phone (Mega-Pod ships in M5); weekly look at the performance dashboard: crash rate and FPS on phones under 2 GB |
