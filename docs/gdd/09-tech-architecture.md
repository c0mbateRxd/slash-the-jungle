# 09 · Technical Architecture

Part of the [GDD master](00-master.md). Sources: `docs/research/luau-tech-2026-12.md`, `docs/research/tools-2026-12.md`. Tools to install: [13-toolchain.md](13-toolchain.md).

## Rules

1. Luau source lives only in `src/`; Rojo syncs it into Studio. Studio MCP is used to inspect, playtest, read the console and take screenshots, never to edit synced scripts.
2. The client plays effects immediately; the server decides everything that has value (coins, HP, summons, purchases).
3. All numbers live in `src/shared/Config/` (`Economy.json` is synced by Rojo as a ModuleScript and is the same file `tools/econ_sim.py` reads).
4. Vanilla Luau modules, no frameworks.
5. No `Instance.new` or `Destroy` in the hot loops (vines, orbs, damage text, sounds): use pools.

## Folder layout (Rojo)

```
src/
  shared/                 -> ReplicatedStorage.Shared
    Config/
      Economy.json        numbers (moved from tools/economy.json at M1)
      Zones.luau          ZoneConfig rows: DepthRange, DrainPerSec, HazardType, LightRadius, GravityScale
      Heroes.luau         hero rows: id, rarity, archetype, ultimateTemplate, palette
      Products.luau       pass and product ids, prices, effects
      Events.luau         the 6 event options and their defaults
    Formulas.luau         pure functions: columnHp, columnCoins, cost, round3, swingDamage
    SummonOdds.luau       pure: odds(luck), roll(rng, luck, pity); used by both server and UI
    Format.luau           1.25T suffix formatting
    Remotes.luau          creates and names every RemoteEvent/RemoteFunction
  server/                 -> ServerScriptService.Server
    Bootstrap.server.luau
    Data/ProfileStore.luau        vendored, version 1.0.3
    Data/DataSchema.luau          SchemaVersion, template, MIGRATIONS[v]
    Data/PlayerData.luau          session start/end, Reconcile, purchase cache
    Lane.luau                     per-player vine HP tables, regrowth, cut batches
    Combat.luau                   swing checks, boss fights, ultimates (one server call each)
    Summon.luau                   Gems/Crystals, pity, traits, announcements
    Economy.luau                  coins, upgrades, Rebirth, Dojo, offline payout
    Receipts.luau                 ProcessReceipt with the 50-ID cache and a 10 s save wait
    LiveOps.luau                  LiveOps/Schedule key, Mega-Pod, weather
    Telemetry.luau                AnalyticsService events
  client/                 -> StarterPlayerScripts.Client
    Bootstrap.client.luau
    Input.luau                    InputAction / InputContext: Move, Jump, Skill
    Camera.luau                   Scriptable, BindToRenderStep(Camera+1)
    LaneView.luau                 vine pool (60 parts over a 40 m window), regrowth visuals
    Pools.luau                    generic part, billboard and sound pools
    Hud.luau, Panels/*.luau       HUD and the upgrade, summon, squad, shop and settings panels
    Fx.luau, Audio.luau           hit-stop, particles, combo pitch
tools/
  econ_sim.py, economy.json      simulator (Python), shared numbers
```

## Networking

| Remote | Direction | Payload | Limit |
|---|---|---|---|
| `CutBatch` | client → server | `{columnIds}` | ≤ 5 per second |
| `LaneDelta` | server → client | `{depth, hpFraction}` changes | ≤ 5 Hz |
| `Slam`, `Ultimate` | client → server | none | cooldown checked on the server |
| `Summon` | client → server (RemoteFunction) | `{currency, count}` | 1 per 0.5 s |
| `BuyUpgrade` | client → server | `{card, mode=one/max}` | |
| `State` | server → client | coins, gems, spore, bag | on change, ≤ 10 Hz |

Only the owner's client receives its lane deltas. Other players see each other only in the hub and the Mega-Pod lane.

## Data (ProfileStore 1.0.3, one ModuleScript)

- Template (version 1): `Coins, Gems, Crystals, Upgrades{blade,lungs,speed}, ZoneCleared, Rebirths, Heroes[≤100]{id, stars, shiny, trait}, Squad[4], Dojo[6], Pity{leg, myth, trait}, Passes{}, LastOnline, LoginStreak, PurchaseIdCache[≤50], Settings{}`.
- `MIGRATIONS[v]` functions run on load; Saturday updates only add keys. A server running an older version never writes a profile whose `SchemaVersion` is newer than its own (it kicks the player with "Update available, rejoin").
- **Receipts:** grant the product, push the PurchaseId into the cache, then wait (at most 10 s, while `Profile:IsActive()`) for the id to appear in `Profile.LastSavedData`. Only then return `PurchaseGranted`; otherwise return `NotProcessedYet`. The 10 s is a wait on ProfileStore's auto-save, not an extra save call per purchase.
- DataStore budget: 300 + CCU requests per minute in total (Roblox, 29 Jul 2026). Leaderboard writes happen at most once a minute per player.

## Performance

- `Workspace.StreamingEnabled = false`. Each player's lane is small, and the client owns its pools.
- Vine pool: 60 parts over a 40 m window; parked by CFrame (not reparented); `BulkMoveTo` is added only if the profiler shows more than 2 ms per frame.
- Damage text: 24 pooled BillboardGuis; when all are busy the oldest is reused; `MaxDistance` is set.
- Level-of-detail rules: above 6 players nearby or a frame over 16.6 ms, hide other players' heroes and damage text.
- Budget per frame on a phone: 300 draw calls **[TARGET]** (Roblox guidance is 500), 16.6 ms.

## Movement and camera

- `PlaneConstraint` added to the character on `CharacterAdded` (server), the documented way to remove the third dimension.
- Input through the Input Action System (fully released 11 Jun 2026; default player scripts switch in early 2027; `GetMoveVector` removed mid-2027). Set `Workspace.PlayerScriptsUseInputActionSystem = true`. Move = `MoveAction.X` only; Jump = jump action; slam = jump while in Freefall.
- Camera: `Scriptable`, updated in `BindToRenderStep` at `RenderPriority.Camera + 1`, side view, distance 24 studs (the official tutorial's `CAMERA_DEPTH = 24`), leading the player by 6 studs in their walking direction.
