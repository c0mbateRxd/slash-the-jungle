# Roblox phone-first optimization reference (2025-2026)

This report compiles verified 2025-2026 Roblox optimization rules, limits, and measurement methods for a phone-first 2.5D game (12-player servers, pooled parts, `BillboardGui` damage numbers, particles, `ScreenGui` HUD). Items in `docs/research/build-refs/perf.md` are referenced rather than repeated.

## Client rendering and UI

Unified Lighting launched globally in January 2025, replacing legacy `Lighting.Technology` (`Voxel`, `ShadowMap`, `Future`) with `LightingStyle` (`Realistic` or `Soft`) and `PrioritizeLightingQuality`. Disabling `CastShadow` on small parts and hiding shadows and particles in Low Graphics mode limits GPU fill rate.

| Area | Rule | Limit / number | Source URL | Trust |
|---|---|---|---|---|
| Lighting | Use `Soft` `LightingStyle` or `PrioritizeLightingQuality = Disabled` on mobile; set `CastShadow = false` on small parts | Shadows auto-disable below quality 4; `UNVERIFIED` frame-time delta on 2 GB phones | https://create.roblox.com/docs/reference/engine/classes/Lighting | High |
| Highlights | Destroy unused `Highlight` instances instead of `Enabled = false` (disabled ones still hold slots) | 255 simultaneous `Highlight` instances max | https://create.roblox.com/docs/reference/engine/classes/Highlight | High |
| Texture size | Match textures to screen/world footprint; pack UI icons into sprite sheets (`ImageRectOffset`/`ImageRectSize`) | Up to 4096x4096; 256x256 (5x5 studs), 512x512 (10x10), 1024x1024 (20x20, 4x VRAM of 512x512) | https://create.roblox.com/docs/performance-optimization/improve | High |
| Beams | Keep `Beam` textures small (128x128 or 256x256) and limit `Segments` and transparent overlap | `UNVERIFIED` per-beam draw-call cost | https://create.roblox.com/docs/reference/engine/classes/Beam | High |
| ScreenGui hiding | Set `ScreenGui.Enabled = false` for hidden panels instead of off-screen moves; exclude `TouchGui` | `Enabled = false` halts rendering and input | https://create.roblox.com/docs/reference/engine/classes/ScreenGui | High |
| ZIndex layering | Keep `ZIndexBehavior = Enum.ZIndexBehavior.Sibling` to avoid cross-tree sorting | Default is `Sibling` | https://create.roblox.com/docs/reference/engine/enums/ZIndexBehavior | High |
| UI layout & text | Avoid nested `AutomaticSize`, extra `ClipDescendants`, and `UIStroke` on scrolling lists; pair `TextScaled` with `UITextSizeConstraint` | `UNVERIFIED` layout ms; UI draw calls concerning > ~150 (guest) | https://create.roblox.com/docs/reference/engine/classes/GuiObject | High |
| Event-driven HUD | Update HUD on state-change signals rather than polling in `Heartbeat` or `PreRender` | 0 updates on idle frames | https://create.roblox.com/docs/performance-optimization/improve | High |

## Physics and collision

Our 12-player hub and Mega-Pod lane keep characters in one plane via `PlaneConstraint` and a non-self-colliding `Players` collision group. Stripping unused spatial flags (`CanCollide`, `CanTouch`, `CanQuery`) and lowering `CollisionFidelity` prevents broad-phase and raycast work on pooled and decorative parts.

| Area | Rule | Limit / number | Source URL | Trust |
|---|---|---|---|---|
| Part flags | Set `Anchored = true` on static/CFrame-parked parts; set `CanCollide = false`, `CanTouch = false`, and `CanQuery = false` on decorative parts and VFX | Disables collision broad-phase, `.Touched` tracking, and `Raycast`/`GetPartsInPart` checks | https://create.roblox.com/docs/reference/engine/classes/BasePart | High |
| Mesh collision | Use `Box` for decorative meshes, `Hull` for chunky props, `Default` for concavities, and avoid `PreciseConvexDecomposition` | `Box` < `Hull` < `Default` < `PreciseConvexDecomposition` in memory and physics cost | https://create.roblox.com/docs/reference/engine/enums/CollisionFidelity | High |
| Hero rigs | Use `AnimationController` + `Animator` without `Humanoid` for non-player squad rigs, as GDD 12 specifies | Eliminates `Humanoid` state-machine and floor-raycast overhead per hero; `UNVERIFIED` exact ms saved | https://create.roblox.com/docs/performance-optimization/improve | High |

## Memory budgets for low-end phones

Low-end Android devices (< 2 GB RAM) and older iOS devices hit out-of-memory (OOM) crashes before CPU limits. Studio's Device Emulator simulates screen resolution and DPI, not RAM or GPU fill rate, so memory must be checked on physical phones.

| Area | Rule | Limit / number | Source URL | Trust |
|---|---|---|---|---|
| Client memory | Keep total memory below low-end OOM ceilings; watch `UntrackedMemory` and `PlaceMemory` | < 1.3 GB target (guest); < 2 GB Android tracked in Analytics; Error 292 low-memory prompt | https://create.roblox.com/docs/performance-optimization/design | High / Medium |
| Asset reuse | Reuse shared `MeshContent`, `TextureContent`, and materials across vines and heroes | Shared assets allocate one memory block | https://create.roblox.com/docs/performance-optimization/improve | High |
| Pooling vs `nil` | Park pooled instances by `CFrame` instead of reparenting to `nil` (disrupts mobile GC) | Zero instance creation/destruction in hot loops | https://create.roblox.com/docs/performance-optimization/improve | High |
| Emulator caveat | Do not rely on Studio Device Emulator for memory or FPS sign-off | Inaccurate for memory and GPU/CPU speed | https://create.roblox.com/docs/studio/testing-modes#device-emulation | High |

## Networking and replication

Our architecture batches cuts into `CutBatch` (<= 5/s), deltas into `LaneDelta` (<= 5 Hz), and `State` diffs (<= 10 Hz). Compact payloads, `UnreliableRemoteEvent` for droppable cosmetics, and bounded attribute updates protect mobile connections.

| Area | Rule | Limit / number | Source URL | Trust |
|---|---|---|---|---|
| Remote rate & size | Throttle client-to-server remotes; use `UnreliableRemoteEvent` for ephemeral cosmetics | `UnreliableRemoteEvent` drops > 1,000 bytes; ~500 fires/s client throttle; < 50 KB/s receive (guest) | https://create.roblox.com/docs/reference/engine/classes/UnreliableRemoteEvent | High / Medium |
| Binary packing | Pack dense numeric arrays into `buffer` instead of dictionary tables | Compressed on wire; exact ratio `UNVERIFIED` | https://create.roblox.com/docs/reference/engine/libraries/buffer | High |
| Attributes vs ValueBases | Use Attributes for general state (`LeadHeroId`, `Rebirths`, `IsVip`); avoid > 15 Hz updates (names replicate) | Zero child `Instance` overhead; `UNVERIFIED` exact byte overhead | https://create.roblox.com/docs/studio/instance-attributes | High |
| Network ownership | Keep server-authoritative gameplay independent of client ownership; never tween parts on the server | Server tweens replicate every frame | https://create.roblox.com/docs/performance-optimization/improve | High |

## Server execution and DataStores

The server runs at 60 Hz (16.67 ms per `Heartbeat`). For 12-player servers using ProfileStore, DataStore budgets scale with CCU and shutdowns have a 30-second cap.

| Area | Rule | Limit / number | Source URL | Trust |
|---|---|---|---|---|
| Server frame budget | Keep all `Heartbeat` work (vine regrowth, Mega-Pod carrier checks, state flushing) under the 60 Hz step budget | 60 FPS cap (16.67 ms/frame); keep server memory under 50% of `6.25 GiB + 100 MiB * maxPlayers` (~7.42 GiB for 12 players) | https://create.roblox.com/docs/performance-optimization/identify | High |
| DataStore throughput | Coalesce profile saves and use `UpdateAsync` rather than `SetAsync` for player state to prevent race-condition overwrites | Reads: `300 + 40 * CCU`/min (25 MB/min/key); Writes: `300 + 20 * CCU`/min (4 MB/min/key) | https://create.roblox.com/docs/cloud-services/data-stores/error-codes-and-limits | High |
| Shutdown saving | Run per-player `BindToClose` saves concurrently via `task.spawn` and yield until all complete | 30 s hard server shutdown timeout | https://create.roblox.com/docs/cloud-services/data-stores/error-codes-and-limits | High |

## Luau runtime optimization

Luau uses `--!optimize 2` by default in live experiences (`1` in Studio). Native code generation (`--!native`) compiles to machine code on servers and Android clients, trading extra memory and a platform code-size cap for faster math.

| Area | Rule | Limit / number | Source URL | Trust |
|---|---|---|---|---|
| Native code gen | Add `--!native` or `@native` only to math-heavy modules (e.g., `Formulas.luau`, `Lane.luau`); skip UI and glue scripts | Supported on servers, Studio, and Android clients; platform code-size cap (`UNVERIFIED` exact MB limit) | https://create.roblox.com/docs/luau/native-code-gen | High |
| Table pre-allocation | Use `table.create(n, v)` when array size is known and `table.clear(t)` to reuse scratch tables without triggering GC | Preserves allocated array and hash capacity | https://create.roblox.com/docs/reference/engine/libraries/table | High |
| Hot-loop allocations | Cache service/function locals outside loops, avoid defining closures inside `PreRender`/`Heartbeat`, and use `table.concat` over repeated `..` | Reduces incremental GC pauses | https://create.roblox.com/docs/luau/tables | High |
| Task scheduler | Use `task.spawn`, `task.defer`, `task.delay`, and `task.wait` instead of legacy `wait()` and `spawn()` | Resumes on engine scheduler step without legacy 30 Hz throttling | https://create.roblox.com/docs/reference/engine/libraries/task | High |

## Load time, battery, and thermal

Join time depends on `ReplicatedFirst`/`ReplicatedStorage` size and `ContentProvider:PreloadAsync()`. On mobile, sustained draw calls and transparent overdraw drive GPU heat, triggering OS thermal throttling.

| Area | Rule | Limit / number | Source URL | Trust |
|---|---|---|---|---|
| Fast first screen | Keep `ReplicatedFirst` minimal (loading UI and script only); call `ReplicatedFirst:RemoveDefaultLoadingScreen()` after parenting UI | `ReplicatedFirst` replicates before `ReplicatedStorage` and `Workspace` | https://create.roblox.com/docs/reference/engine/classes/ReplicatedFirst | High |
| Targeted preloading | Pass only critical immediate assets (HUD icons, hub/zone-1 textures) to `ContentProvider:PreloadAsync()`; never pass `game:GetDescendants()`, and do not use `RequestQueueSize` for progress bars | Always pair with a timeout fallback | https://create.roblox.com/docs/reference/engine/classes/ContentProvider | High |
| Thermal & battery | Cap mobile work by minimizing transparent overdraw, `Highlight` count, and particle emission rates; expose Low Graphics mode | Mobile clients default to 60 FPS cap to limit battery drain and thermal throttling | https://create.roblox.com/docs/performance-optimization/design | High |

## Measurement and profiling

Every budget in this project must be measured in live or mobile-tethered sessions rather than inferred from Studio desktop runs.

| Tool | What to check | Key metrics / tabs / labels | Source URL | Trust |
|---|---|---|---|---|
| `Stats` service | Runtime telemetry in Luau scripts (client and server) | `DataReceiveKbps`, `PhysicsReceiveKbps` (combined = UI network receive), `DataSendKbps`, `HeartbeatTimeMs`, `InstanceCount`, `GetMemoryUsageMbForTag(Enum.DeveloperMemoryTag)` (requires `MemoryTrackingEnabled`) | https://create.roblox.com/docs/reference/engine/classes/Stats | High |
| Developer Console (`F9` / `/console`) | Live memory, network, and script output on client and server | `Log` (Client/Server), `Memory` (`PlaceMemory`, `CoreMemory`, `Luau Heap` snapshots), `Network` (HTTP/DataStore calls) | https://create.roblox.com/docs/studio/developer-console | High |
| MicroProfiler (`Ctrl+F6` / `Ctrl+F8` / mobile `IP:port`) | Per-frame CPU/GPU bottlenecks and custom `debug.profilebegin` scopes | Frame bars (16.67 ms = 60 FPS), GPU Wait > 2.5 ms (red), server 60-frame capture via `F9` | https://create.roblox.com/docs/performance-optimization/microprofiler | High |
| Performance Dashboard | Production P50/P90 FPS and crash rates across place versions | Creator Hub Monitoring tab, `< 2 GB` Android crash tracking | https://create.roblox.com/docs/performance-optimization/monitor | High |

## Top 20 rules for this game

1. Pool hot-loop instances (`LaneView` vines, `MegaPod` parts, 24 `BillboardGui` damage numbers, particles, sounds) and park by `CFrame`, never `nil`.
2. Keep `Workspace.StreamingEnabled = false` for the 2.5D lane, and verify `PlaceMemory` on a low-end phone.
3. Set `CanCollide`, `CanTouch`, and `CanQuery` to `false` on pooled vines, VFX parts, and parallax layers.
4. Set `CastShadow = false` on hero parts, vines, and small props; disable shadows and particles in Low Graphics mode.
5. Keep `LightingStyle = Soft` (or `PrioritizeLightingQuality = Disabled`) so lighting does not bottleneck mobile GPUs.
6. Limit `Highlight` to Shiny/Secret lead-hero proxies (<= 12 in a 12-player server, under the 255 cap); destroy unused ones.
7. Draw full 3-4 hero squads only for the local player; use 12 pooled single-hero proxies (`AnimationController` + `Animator`, no `Humanoid`) for others.
8. Size textures to display footprint (128x128 or 256x256 for particles/beams, <= 512x512 for props) and pack HUD icons into sprite sheets.
9. Set `BillboardGui.MaxDistance = 60` and fixed sizes on the 24 pooled damage numbers to avoid layout churn.
10. Set `ScreenGui.Enabled = false` for closed panels while keeping `TouchGui` enabled.
11. Keep `ZIndexBehavior = Sibling` on every `ScreenGui`; avoid nested `AutomaticSize`, unnecessary `ClipDescendants`, and `UIStroke` on scrolling grids.
12. Update HUD elements on `State` / `ClientState` diff signals, never inside `PreRender` or `Heartbeat`.
13. Tween UI and VFX on the client only; never run `TweenService` on replicated server parts.
14. Keep `CutBatch` <= 5/s, `LaneDelta` <= 5 Hz, and `State` diffs <= 10 Hz so client receive stays under 50 KB/s.
15. Use `UnreliableRemoteEvent` (< 1,000 bytes) only for droppable cosmetic broadcasts, never for `CutBatch`, `Summon`, or currency.
16. Store `LeadHeroId`, `Rebirths`, and `IsVip` as Player Attributes instead of `ValueBase` instances; avoid > 15 Hz updates.
17. Apply `--!native` only to math-heavy modules (`Formulas.luau`, `Lane.luau`); avoid closures or new tables in hot loops.
18. Pre-allocate fixed arrays with `table.create` and reuse scratch tables with `table.clear` to cut GC stutters.
19. Preload only essential join/hub assets in `ReplicatedFirst` via `ContentProvider:PreloadAsync()` with a timeout fallback; never pass `game:GetDescendants()`.
20. Coalesce ProfileStore saves, use `UpdateAsync` semantics, and run `BindToClose` saves concurrently with `task.spawn` within 30 s.

## Budgets table

| Metric | Target for this game | Documented limit / basis | Source URL | Trust |
|---|---|---|---|---|
| Client frame time | <= 16.67 ms (60 FPS) | 60 FPS mobile default cap (33.33 ms = 30 FPS) | https://create.roblox.com/docs/performance-optimization/microprofiler | High |
| Client memory | <= 800 MB `[TARGET]` (`UNVERIFIED` on device) | < 1.3 GB expert target; < 2 GB Android OOM risk | https://create.roblox.com/docs/performance-optimization/design | High / Medium |
| Draw calls | <= 300 in lane `[TARGET]` | < 1,000 baseline guidance; < 500 guest target; > 150 UI concerning | https://create.roblox.com/docs/performance-optimization/design | High / Medium |
| Active parts | <= 500 in lane (40 vine + 60 Mega-Pod + rigs + boss + parallax) `[TARGET]` | `UNVERIFIED` hard cap; <= 200,000 triangles on screen `[TARGET]` vs 1,000,000 baseline | https://create.roblox.com/docs/performance-optimization/design | High |
| Particles | <= 40 active emitters `[TARGET]`; `Emit(n)` pooled | Each emitter ~1 draw call (guest observation, `UNVERIFIED` guarantee) | https://create.roblox.com/docs/performance-optimization/improve | High / Medium |
| GUIs | <= 24 pooled `BillboardGui`s (`MaxDistance = 60`); <= 150 UI draw calls | `BillboardGui` ~1 draw call each (community observation, `UNVERIFIED` guarantee) | https://create.roblox.com/docs/reference/engine/classes/BillboardGui | High / Medium |
| Network receive | <= 25 KB/s steady `[TARGET]` | < 50 KB/s client receive target (guest article); 1,000 B `UnreliableRemoteEvent` cap | https://create.roblox.com/docs/reference/engine/classes/UnreliableRemoteEvent | High / Medium |
| Server Heartbeat | <= 8 ms `[TARGET]` | 16.67 ms hard 60 Hz step budget; server memory < 50% of ~7.42 GiB | https://create.roblox.com/docs/performance-optimization/identify | High |
