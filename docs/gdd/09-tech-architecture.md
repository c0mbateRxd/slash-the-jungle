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
      Zones.luau          names, colours and asset ids per zone only; zone numbers live in Economy.json `zones`
      Heroes.luau         hero rows: id, rarity, archetype, ultimateTemplate, palette
      Products.luau       pass and product ids, prices, effects
      Events.luau         event keys and defaults: yieldMult 1, luckAdd 0, shinyMult 1, megapodIntervalS 900 (clamped 60–3600), enabledFeatures {}
      Sounds.luau         sound asset ids and volumes for the list in 07
    Formulas.luau         pure functions: columnHp, columnCoins, cost, round3, swingDamage, zoneAt, ultimateMove
    SummonOdds.luau       pure: odds(luck), roll(rng, luck, pity); used by both server and UI
    OfferRules.luau       pure: which offer card may show now (06); tested by the server self-test
    Format.luau           1.25T suffix formatting
    Remotes.luau          creates and names every RemoteEvent/RemoteFunction (loaded first; requires nothing)
  server/                 -> ServerScriptService.Server
    Bootstrap.server.luau         requires modules in the order below; a module requires only modules above it
    SelfTest.server.luau          Studio only: runs every shared and server selfTest()
    Data/ProfileStore.luau        vendored, version 1.0.3
    Data/DataSchema.luau          SchemaVersion, template (Reconcile fills added keys)
    Data/PlayerData.luau          session start/end, Reconcile, purchase cache (2)
    Telemetry.luau                AnalyticsService events            (load order 1)
    LiveOps.luau                  LiveOps/Schedule key, event values, feature flags, weather, server luck (3; PlayerData is 2)
    Lane.luau                     per-player lane: serverX, vine HP, regrowth, cut batches, bosses, hazards; fires onBank, onOutOfSpore, onBossKill, onHubReturn (4)
    Combat.luau                   Slam and Ultimate requests (5)
    MegaPod.luau                  the shared lane event (uses Lane.consumeSwingToken) (6)
    Summon.luau                   Gems/Crystals, pity, traits, addHero, announcements (7)
    Economy.luau                  coins, upgrades, Rebirth, Dojo, offline payout, offer triggers (Starter Pack, Deep Lungs) (8)
    Receipts.luau                 ProcessReceipt with the 50-ID cache and a 15 s save wait (9)
  client/                 -> StarterPlayerScripts.Client
    Bootstrap.client.luau
    Input.luau                    InputAction / InputContext: Move, Jump, Skill, Recall
    Camera.luau                   Scriptable, BindToRenderStep(Camera+1)
    LaneView.luau                 vine pool (one part per 1 m column over a 40 m window), regrowth visuals
    Pools.luau                    generic part, billboard and sound pools
    Hud.luau, Panels/*.luau       HUD and the upgrade, summon, squad, shop and settings panels
    Theme.luau                    builds the one StyleSheet (design tokens) from 06
    Autopilot.luau                Auto-Delve movement (01)
    Panels/DailyShop.luau, Panels/Index.luau
    Fx.luau, Audio.luau           hit-stop, particles, combo pitch
tools/
  econ_sim.py, economy.json      simulator (Python), shared numbers
```

## Networking

| Remote | Direction | Payload | Limit |
|---|---|---|---|
| `CutBatch` | client → server | `{frontIndex, ...}`, one per swing (boss = `−zone`) | ≤ 5 batches/s; token bucket (02) |
| `LaneDelta` | server → client | `{index, hpFraction, dmg, crit, regrowAt?}` per hit column (`regrowAt` on a kill) | ≤ 5 Hz |
| `Slam` | client → server | `{x}` | Freefall, 1 s cooldown, x within 1 m of `serverX` |
| `Ultimate` | client → server | none | lead hero charge 100% (server counts cuts) |
| `Recall` | client → server | `{mode = "hold_start" \| "hold_cancel" \| "tap"}` | hold: server completes after 2.5 s if `serverX` moved ≤ 0.5 m and no hazard hit (if not, `State` sends `recall = "cancelled"`); tap: only while Spore < 30%, 25% bag fee |
| `SetSquad` | client → server | `{uids}` | uids owned, ≤ squad size (3, or 4 with the pass); `uids[1]` is the lead |
| `AutoDelve` | client → server | `{on}` | only in the hub, after the zone 1 boss (01) |
| `Claim` | client → server | `{what = "login" \| "free_summon"}` | UTC day / 4 h checks |
| `CollectPod` | client → server | `{index}` | once per pod per delve; within 1.5 m of `serverX`; airborne |
| `RollTrait` / `ConfirmTrait` | client → server | `{uid}` / `{accept}` | 2 per second; one pending roll at a time |
| `Rebirth` | client → server | none | cost and zone 2 clear checked |
| `RedeemCode` | client → server | `{code}` | 1 per 2 s; case-insensitive |
| `KeepLoot` | client → server | `{choice = "decline"}` | only while `PendingKeepLootBag` > 0. The 29 R$ choice is a normal product prompt: `ProcessReceipt` moves `PendingKeepLootBag` (coins already multiplied, as banked) into Coins. Rewarded video is a later update |
| `BuyDailyShop` | client → server | `{slot = 1..4}` | 2 per second; once per slot per UTC day |
| `UpdateSetting` | client → server | `{key, value}` | keys from the settings list in 06, plus `notesSeen` (integer) |
| `ClientEvent` | client → server | `{kind = "ftue" \| "offer_view", value}` | 1 per second for each kind; `offer_view` values are the `offer_view.trigger` list of 10; FTUE steps the client sees (1, 3, 5, 7) only move `FtueStep` forward; the server sets steps 2, 4, 6 and 8 itself |
| `SummonResult` | server → client | `{results = [{heroId, shiny, rarity, starUp, overflowGems}]}` | after every roll or hero grant: Summon, free summon, daily shop slots 3 and 4, login day 7, Starter Pack; the FTUE Epic's reveal fires at the first bank |
| `MarkHeroSeen` | client → server | `{heroId}` | 2 per second; adds to `SeenHeroes` |
| `Hazard` | server → client | `{kind, x, atUtc}` thorn-wave warnings | per wave |
| `Announce` | server → all clients | `{kind = "pull" \| "server_luck", playerName, heroId?, shiny?}` | 1 per 10 s per server for each kind |
| `MegaPodAction` | client → server | `{action = "cut" \| "carry", index}` | 6 per second; rules below |
| `MegaPodState` | server → all clients | `{laneHp, podX, carrier, timer}` | 5 Hz |
| `Summon` | client → server (RemoteFunction) | `{currency, count}` → `{ok, err?}`; the reveal comes only from `SummonResult` | 1 per 0.5 s |
| `BuyUpgrade` | client → server | `{card, mode = "one" \| "max"}` | |
| `InitState` | server → client | once on join: every profile key except `PurchaseIdCache`, plus session values (spore, bag, restricted flag, live events, `dojoJoin {coins, hours}`, `loginReady`, autoDelve `off`/`on`/`retreat`, inMegaPod, Mega-Pod state, `serverLuckUntil`, pending `offer`) | once |
| `State` | server → client | `{key = value}` for changed keys only (including `autoDelve` = `retreat`/off and live event values when an event or Blood Bloom starts or ends) | ≤ 10 Hz |

**Mega-Pod rules.** Entry: touching the hub portal at x = −10 m while `serverX` ≤ 0; the player starts at x = 1 m. `cut` is accepted only for the lane's first living column within 2 m of `serverX` (and uses `Lane.consumeSwingToken`). `carry` is accepted only when nobody carries the pod, the player's 1 s re-grab cooldown has passed, and `serverX` is within 1.5 m of the pod. The carrier's x is tracked by `MegaPod` at ≤ 5.6 m/s × 1.15; the pod drops if it moved < 0.1 m in 3 s, or got less than 2 m closer to the hub in any 5 s; it is delivered at x ≤ 0.5 m, which ends the event at once. A player without the pod leaves by walking to x ≤ 0 in that lane.

`PlayerData` owns `pushState(player, patch)` and `sendInitState(player, snapshot)`; every other module changes data through it, so one place sends updates. `Bootstrap` builds the session part of the snapshot (Spore, bag, autoDelve, inMegaPod, Mega-Pod state, live events, `serverLuckUntil`, offer) from `Lane`, `MegaPod` and `LiveOps` once the profile has loaded, so `PlayerData` requires none of them. Server modules load in the order Telemetry, PlayerData, LiveOps, Lane, Combat, MegaPod, Summon, Economy, Receipts; a module requires only modules before it, so there are no require cycles. `Lane` owns lane state and is the only sender of `LaneDelta` (boss hits use index `−zone`); `Lane` also owns boss HP, the weak-point clock, `fieldUntil`, and every `serverX` rule in both lanes (including PlaneConstraint z and WalkSpeed); `Combat` and `MegaPod` change it only through `Lane.damageColumns`, `Lane.damageBoss`, `Lane.applyDash`, `Lane.setField`, `Lane.setMegaPod`, `Lane.setCarrier` and read it with `Lane.getServerX`. `PlayerData` keeps the friends-in-server count. So `Lane` needs only `PlayerData` and `LiveOps`. `Lane` fires `onBank`, `onOutOfSpore`, `onBossKill` and `onHubReturn`; `Bootstrap` connects `Economy` (first-bank Gems, the Starter Pack and Deep Lungs offers) and `Summon` (the FTUE Epic reveal) to them, so `Lane` never requires a later module. Only the owner's client receives its lane deltas. Other players are visible only in the hub and the Mega-Pod lane.

## Data (ProfileStore 1.0.3, one ModuleScript)

Template, version 1 (every V1 key exists from the start; defaults in brackets; no key defaults to nil, so `Reconcile` and the self-test work):

| Group | Keys |
|---|---|
| Currencies | `Coins` [0], `Gems` [0], `Crystals` [0], `TraitScrolls` [0] |
| Progress | `Upgrades {blade, lungs, speed}` [0s], `ZoneCleared` [0], `MaxZoneEverCleared` [0, never reset], `BestDepth` [0, this life], `Rebirths` [0], `UltimateCharge` [0, reset on Rebirth], `AutoDelveUnlocked` [false, survives Rebirth], `FtueStep` [0], `FirstBankDone` [false], `FtueEpicGranted` [false], `FirstJoinUtc` [set on first join] |
| Heroes | `Heroes` [{} up to 100 `{uid, heroId, shiny, stars, trait}`], `NextHeroUid` [1], `Squad` [{} up to 4 uids], `PendingTrait` [false, or `{uid, trait}`; a trait is `false` or an index 1–6 into `Economy.json` `traits`], `SeenHeroes` [{} heroIds seen in the Index, for the red dot], `Pity {leg, myth, trait}` [0s] |
| Daily | `LoginStreak` [0], `LastLoginClaimUtc` [0], `LoginDay7HeroClaimed` [false], `LastFreeSummonUtc` [0], `PendingKeepLootBag` [0, set when Spore runs out with coins in the bag; cleared by decline (or closing the screen), receipt, Rebirth, or the next delve], `DailyShop {dayIndex, bought}` [0 = floor(utcSeconds / 86400), {}], `LastLungsOfferUtc` [0] |
| Shop | `Passes` [all 6 pass keys false; a cache], `StarterPack {shownUtc, bought}` [0, false], `Potions {luck50, luck100}` [0, 0 UTC end times], `RedeemedCodes` [{}], `PurchaseIdCache` [{} up to 50] |
| Other | `Settings` [the keys and defaults of the settings table in 06, plus `notesSeen` 0], `LastOnline` [0], `SchemaVersion` [1] |

- **Join:** `PolicyService` in `pcall`, failing closed (restricted). The 6 `UserOwnsGamePassAsync` checks run in parallel `pcall`s; a failed check keeps the cached value. `PromptGamePassPurchaseFinished` updates `Passes` live.
- The Dojo is not saved: it is recomputed as the 6 strongest heroes outside the squad. The squad limit is 3, or 4 with the +1 Slot pass (checked on `SetSquad`).
- Saturday updates only add keys, and `Profile:Reconcile()` fills them with defaults, so `SchemaVersion` stays 1. It changes only for a breaking change (none planned); only then does an older server refuse a newer profile (kick with "Update available, rejoin", event `schema_mismatch_kick`).
- **Receipts:** (0) if the player's profile has not loaded yet (a pending receipt can arrive at join), wait for it for up to 15 s while the player is in the game, else return `NotProcessedYet`; (1) if the PurchaseId is in `Profile.LastSavedData.PurchaseIdCache` (already saved), return `PurchaseGranted` without granting again; if it is only in the in-memory cache (a retry while its save is in flight), skip the grant and go to step 3; (2) otherwise grant, push the id into the cache and call `Profile:Save()`; if a save is already in flight, wait for it to finish (`OnAfterSave`) and, if the id is not in that save's `LastSavedData`, call `Profile:Save()` once more; (3) wait at most 15 s (`receipt_wait_s`), while `Profile:IsActive()`, for the id to appear in `Profile.LastSavedData`; then return `PurchaseGranted`, or `NotProcessedYet` on timeout. No shutdown wait is needed: the grant and its PurchaseId are always saved together, so if the session ends first, either the final save holds both (the retry returns `PurchaseGranted` without granting again) or neither (the retry grants once). At a 1.3% payer rate, the extra saves are a few per minute even at 10,000 players, inside the `300 + CCU` per minute budget.
- DataStore budget: 300 + CCU requests per minute in total (Roblox, 29 Jul 2026).

## Performance

- `Workspace.StreamingEnabled = false`. Each player's lane is small, and the client owns its pools.
- Vine pool: one part per column over a 40 m window (about 2.5× the ~15 m the camera shows); parked by CFrame (not reparented); `BulkMoveTo` is added only if the profiler shows more than 2 ms per frame.
- Damage text: 24 pooled BillboardGuis; when all are busy the oldest is reused; `MaxDistance` is set.
- Other players always show only their lead hero (no particles), from a pool of 12 pre-made proxies; full squads are drawn only for the local player. Above a 16.6 ms frame, other players' damage text is hidden too.
- Budget per frame on a phone: 300 draw calls **[TARGET]** (Roblox mobile guidance: under 1,000), 16.6 ms. Details in [12](12-art-style.md).
- `Players.MaxPlayers = 12`. Characters go into a `Players` collision group that does not collide with itself, so players on the shared hub and Mega-Pod lane (all on one plane) never block each other.

## Movement and camera

- `PlaneConstraint` added to the character on `CharacterAdded` (server), the documented way to remove the third dimension. Its `Attachment0` sits on one anchored, invisible world part per player at z = 0, rotated 90° about Y so its primary axis points along world Z (a `PlaneConstraint` keeps motion in the plane normal to that axis); the Mega-Pod portal moves that attachment to z = 40 together with the character. The ground's top surface is y = 0; the rig's `HipHeight` is set so a standing `HumanoidRootPart` is at y = 3 (`standing_root_y_studs`); `WalkSpeed` 32, `JumpHeight` 7.2 (Economy.json `character`).
- Input through the Input Action System (fully released 11 Jun 2026; default player scripts switch in early 2027; `GetMoveVector` removed mid-2027). Set `Workspace.PlayerScriptsUseInputActionSystem = true`. Move = `MoveAction.X` only; Jump = jump action; slam = jump while in Freefall.
- Camera: `Scriptable`, updated in `BindToRenderStep` at `RenderPriority.Camera + 1`, side view, distance 24 studs (the official tutorial's `CAMERA_DEPTH = 24`), leading the player by 6 studs in their walking direction.
