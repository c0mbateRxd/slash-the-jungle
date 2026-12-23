# Prompt audit p05: server anti-cheat and red-team hardening

Verdict: the core (RemoteGuard, honeypots, decaying strikes, Z lock, speed and reach clamps) is built and wired; server-side fly and noclip proof, parts of enforcement, and most of the ten exploit tests are not in full. Counts: 61 DONE, 32 PARTIAL, 7 MISSING, 7 STUDIO-ONLY (107 requirements).

Audit only, no code changed. Source: `docs/review/prompts/p05.md`. Checked on this branch: `rojo build` exit 0, `selene src` 0 errors / 0 warnings, legacy `wait`/`spawn`/`delay` grep 0 matches. Nothing was run in Studio, so no self-test or playtest result is claimed.

Short paths: `Lane` = `src/server/Lane.luau`, `RG` / `MG` / `Enf` = `src/server/Security/{RemoteGuard,MovementGuard,Enforcement}.luau`, `Eco` = `src/shared/Config/Economy.json`, `Feat/` = `src/server/Features/`.

| # | Requirement (short) | Status | Evidence | Gap / what to do |
|---|---|---|---|---|
| | **RemoteGuard** | | | |
| 1 | Central `Security/RemoteGuard.luau` | DONE | RG:153 | |
| 2 | Every `OnServerEvent` / `OnServerInvoke` goes through it | PARTIAL | Lane:2236-2238, src/server/DevPerf.luau:101 | `CutBatch`, `Recall`, `CollectPod`, `PerfReport` are unwrapped: no schema, no bad-payload strike, not in the global budget. Wrap them. |
| 3 | Type check per argument and nested key | DONE | RG:62-108 | Uses `type()`, `typeof()` for Instances. |
| 4 | Reject NaN, inf, -inf | DONE | RG:19-21, 39-46, 78 | |
| 5 | Integer check where required | DONE | RG:79 | |
| 6 | `[min, max]` range clamps | DONE | RG:76-81 | Out of range is rejected, not clamped. |
| 7 | String byte limit and valid UTF-8 | DONE | RG:23-25, 83; Eco:452 | |
| 8 | Table key count and depth limits | DONE | RG:27-37; Eco:453-454 | |
| 9 | Reject mixed number/string keys | DONE | RG:35 | |
| 10 | Reject Instances outside server containers | DONE | RG:96-105; RG:55 | No remote takes an Instance today. |
| 11 | Per-player, per-remote token bucket, budgets from `Eco` `limits` | PARTIAL | RG:141-147; Eco:447-449 | Bucket works; budgets live in `anticheat`, while `limits` holds the separate handler rates. |
| 12 | Global per-player budget | PARTIAL | RG:148; Eco:450-451 | Unwrapped remotes (row 2) do not pay into it. |
| 13 | Memory cleanup on `PlayerRemoving` | DONE | RG:171-175 | |
| 14 | 2-3 honeypot remotes in `Remotes.luau` | DONE | src/shared/Remotes.luau:37-39 | |
| 15 | No client code references them | DONE | grep of `src/client`: 0 hits; names at src/shared/Remotes.luau:37-39 | |
| 16 | Firing one logs and enforces at once | DONE | src/server/Bootstrap.server.luau:65-69; Enf:77-80 | Log is a `warn`, not Telemetry. |
| | **Movement** | | | |
| 17 | `MovementGuard.luau` wired into Lane | DONE | Lane:1665-1713, 1740-1767 | |
| 18 | Never trust client WalkSpeed, JumpPower, state type, position | PARTIAL | Lane:394-411, 1738, 1606-1608; src/server/Combat.luau:73-76 | X is server-clamped, but "airborne" comes from the client-owned Humanoid state (accepted risk, docs/review/server-2026-12.md:150). |
| 19 | Per-player state on Heartbeat with `dt <= 0.25` | PARTIAL | Lane:1906-1913 | `dt` is never clamped. |
| 20 | Credit refill `speed * 1.15 * dt` | PARTIAL | MG:19-20; Eco:470 | Flat 8 studs/s (2 m/s), not 9.2 m/s for normal speed. Only excess over the ceiling spends credit. |
| 21 | `maxBurst = speed * 0.5` (4 m) | PARTIAL | Eco:469 | Cap is 40 studs (10 m), not tied to speed. |
| 22 | Server speed 8.0 m/s normal, 5.6 m/s carrier | PARTIAL | Lane:1643, 1686; Eco:324, 537 | Clamp is right (32 studs/s, -30% carrier); the teleport guard always uses normal speed. |
| 23 | Teleport ceiling `speed * max(dt,0.1) * 3 + 12` metres | PARTIAL | MG:13-14; Eco:466-468; Lane:1686 | Flat part is 12 studs (3 m), not 12 m. |
| 24 | Over ceiling: reject, snap back, high strikes | PARTIAL | Lane:1686-1689, 1746-1747 | Strikes only once credit is spent; no snap from this path (the speed clamp and 6 m drift snap cover `serverX`). |
| 25 | `teleportGraceUntil` for Bank, Recall, Spawn, Mega-Pod | DONE | Lane:610-622, 674, 808, 1119-1122 | |
| 26 | `dashGraceUntil` for Dash ultimate | DONE | Lane:1308, 1683 | |
| 27 | Drift over 6 m: silent `PivotTo` back, keep Y and lane Z | DONE | Lane:1632, 1755-1764 | Also adds a `minor_drift` strike. |
| 28 | Z lock: 2 studs, z=0 lane, z=40 Mega-Pod, snap back | DONE | Lane:1670-1672, 1734; Eco:330, 474 | |
| 29 | Jump math from 7.2 studs height and 196.2 gravity | PARTIAL | Lane:780; Eco:472; MG:29-34 | Height is set; no gravity-derived values, limits are fixed constants. |
| 30 | Reset airtime only on a server raycast hit within 3.8 studs (ignore characters and water) | MISSING | Lane:1697-1701, 1716-1721 | Airtime resets on Humanoid state, so a spoofed "Running" hovers forever on airtime. Water is not ignored either. |
| 31 | `rootY <= groundY + 13.7` | DONE | MG:32; Lane:1716-1721, 1766 | |
| 32 | `airborneTime <= 1.35 s` | PARTIAL | MG:33; Lane:1706 | Number matches; input is the client state (row 30). |
| 33 | Climb rate <= 72 studs/s | DONE | MG:34, 38-39; Lane:1694 | |
| 34 | On fly violation reject airborne Slam and CollectPod | DONE | src/server/Combat.luau:59; Lane:1581 | |
| 35 | On fly violation force the character to the floor | MISSING | Lane:1766-1768 | Only a strike; add a `PivotTo` to ground. |
| 36 | Record a fly strike | DONE | Lane:1708-1712, 1767 | At most one per 1.35 s. |
| 37 | `serverX <= firstLivingVine + 2` and the boss wall | DONE | Lane:400-410, 1731 | |
| 38 | `serverX >= -15 m` | DONE | Lane:32, 410 | |
| 39 | Swept raycast prev to current against solid blockers | MISSING | none | Only the 1D x clamp. Hub walls rely on physics, which the client owns. |
| 40 | `isfinite` on HRP position and CFrame every tick | DONE | Lane:1655-1663, 1740 | |
| 41 | Clamp linear velocity > 250 studs/s | DONE | Lane:1665-1666; Eco:475 | |
| 42 | Clamp angular velocity > 50 rad/s | DONE | Lane:1667; Eco:476 | Zeroed. |
| 43 | Non-self-colliding `Players` collision group | DONE | src/server/Bootstrap.server.luau:25-29; Lane:470-488 | |
| 44 | Reset `Workspace.Gravity` if changed | MISSING | none | |
| | **Combat, ownership, economy** | | | |
| 45 | Harden Lane, Combat, Economy, Summon, Receipts, MegaPod, PlayerData, LiveOps | PARTIAL | rows 2, 46-67 | Open items below. |
| 46 | `CutBatch` token bucket at server `swingsPerSec` | DONE | Lane:1176-1183, 1444 | |
| 47 | `recentMinX` / `recentMaxX` reach window | DONE | Lane:1490-1499, 1771 | Out-of-window hits move to the nearest legal column instead of dropping. |
| 48 | Spore > 0 check | DONE | Lane:1410-1413 | |
| 49 | Boss index checked before vine logic | DONE | Lane:1455-1482 | |
| 50 | Slam cooldown | DONE | src/server/Combat.luau:64-66 | |
| 51 | Slam: server-verified airborne | PARTIAL | src/server/Combat.luau:73-76 | Client Humanoid state (rows 30, 32). |
| 52 | One hit per weak-point window | DONE | Lane:1312-1319, 1347-1352 | |
| 53 | Ultimate charge server-counted, not in hub | DONE | Feat/Ultimate.luau:60-70, 80-90 | |
| 54 | Server owns `uid` before hero morph | DONE | Feat/Summon.luau:437-476 | Morph follows `SetSquad`; there is no `EquipHero` remote. |
| 55 | Ownership before plot place/remove and pet equip | DONE | Feat/BasePlots.luau:86-107; Feat/Pets.luau:147-150 | |
| 56 | A hero cannot be both playable and on a plot | PARTIAL | Feat/BasePlots.luau:62, 99, 165; Feat/Summon.luau:469-477 | `setSquad` does not clear the plot; saved data holds both until the next 1 s tick (it earns nothing meanwhile). |
| 57 | A hero cannot be on two plots; a pet cannot fill two slots | DONE | Feat/BasePlots.luau:102-105; Feat/Pets.luau:58-68, 153-158 | |
| 58 | Plot and pet slot bounds | DONE | Feat/BasePlots.luau:87; Feat/Pets.luau:155 | |
| 59 | Check, change, grant with no yield (codes, summon, upgrade, trait, plots) | DONE | Feat/Summon.luau:320-325; Feat/Meta.luau:125-132; Feat/BasePlots.luau:142-156 | |
| 60 | Base income, Dojo offline: server time, `dt` clamped >= 0 | DONE | Feat/BasePlots.luau:81-83, 190; Feat/Dojo.luau:19-26, 58 | |
| 61 | Login streak, free summon, potions, Starter expiry: server time | DONE | Feat/Meta.luau:33, 254; Feat/Summon.luau:216, 342; Feat/Receipts.luau:119 | |
| 62 | No trust in `.Touched` | DONE | no `Touched` in `src/server`; src/server/MegaPod.luau:167-177 | |
| 63 | Portal, pods, base actions checked against `serverX` and `expectedZ` | PARTIAL | src/server/MegaPod.luau:168; Lane:386-389; Feat/BasePlots.luau:125 | Portal and pods check `serverX` (z is locked by row 28). Plot actions have no distance check. |
| 64 | Receipt checks `LastSavedData` cache, saves before `PurchaseGranted` | DONE | Feat/Receipts.luau:68-90, 193-197 | |
| 65 | Block Starter Pack repeat buys | DONE | Feat/Receipts.luau:99-104, 151-153 | A second purchase is consumed and grants nothing, not even the crystals. |
| 66 | PolicyService fails closed | DONE | src/server/Data/PlayerData.luau:199-210, 241-243 | |
| 67 | Restricted: server rejects Crystal summons | DONE | Feat/Summon.luau:310-312 | |
| 68 | Restricted: server rejects paid Trait Scrolls | PARTIAL | src/shared/Config/Products.luau:51-52; Feat/Receipts.luau:148-149; Feat/Summon.luau (`rollTrait`) | `hidden` is client-side only: a prompted purchase still grants scrolls, and `rollTrait` has no restricted check. |
| 69 | Restricted: no VIP gems or luck | DONE | Feat/Meta.luau:100, 362; Feat/Summon.luau:171; Feat/DailyShop.luau:37 | |
| 70 | Leaderboards write only on Rebirth, leave, new session-best bank | PARTIAL | Feat/Leaderboards.luau:40-62, 156, 166-176; Eco:349 | Also writes changed values every 300 s; no Rebirth hook. Never per second. |
| | **Enforcement** | | | |
| 71 | `Security/Enforcement.luau` | DONE | Enf:68 | |
| 72 | Weights 1 / 2 / 3 / 3 / 100 | DONE | Eco:456 | |
| 73 | Decay 0.25/s | DONE | Enf:19-21; Eco:458 | |
| 74 | Under 6: silent, throttled `Telemetry` log | PARTIAL | Enf:88-91 | Uses `print`; add a Telemetry event. |
| 75 | 6 to 15: `warn` with JobId, kick with that message | PARTIAL | Enf:82-85; Eco:459, 462 | Message and 6 match; `warn` has no JobId; 15+ behaves the same. |
| 76 | Ban on honeypot | DONE | Eco:457; Enf:77-80 | |
| 77 | Ban after repeated exploit kicks across sessions | MISSING | none | Kick count is not saved. |
| 78 | Ban on NaN or negative currency tampering | PARTIAL | Eco:456-457 (`bad_currency`) | Nothing ever calls `strike(..., "bad_currency")`. |
| 79 | `BanAsync` in `pcall`, Studio dry run | DONE | Enf:45-64 | |
| 80 | 24h, 7d, permanent from `GetBanHistoryAsync` | DONE | Enf:24-41, 49-50; Eco:464 | |
| 81 | `ApplyToUniverse`, `ExcludeAltAccounts=false` | DONE | Enf:57-58 | |
| 82 | `ApplyDeviceBlock = true` | MISSING | Enf:52-59 | Add the field (it is in the current BanAsync docs, default false). |
| 83 | Clean `DisplayReason`; `PrivateReason` with code, time, place version | DONE | Enf:44, 55-56; Eco:463 | |
| | **Backdoor audit and boundaries** | | | |
| 84 | DataModel `script_grep` and hierarchy scan of all services | STUDIO-ONLY | no record in docs/ | Open the published place; scan every service named in the prompt. |
| 85 | Delete scripts not synced from `src/` | STUDIO-ONLY | | Same pass; compare against the Rojo tree. |
| 86 | No `require(number)`, `getfenv`, `setfenv`, `loadstring`, hidden remotes | STUDIO-ONLY | `src/` grep clean | Repo is clean; inserted models in the place still need the scan. |
| 87 | Edit `.luau` only in `src/` | DONE | `git ls-files` shows no Luau outside `src/` | Studio-side edits cannot be checked from the repo. |
| 88 | Anti-cheat constants in `Eco` `anticheat` | DONE | Eco:445-478 | |
| | **Tests, gate, delivery** | | | |
| 89 | Studio-only adversarial suite run by `SelfTest.server.luau` | PARTIAL | src/server/SelfTest.server.luau:5-7, 30-53 | Spread over module `selfTest()`s; pure functions, not remote-level attacks. |
| 90 | T1 teleport +200 m rejected and rolled back; Dash/Bank allowed | PARTIAL | Lane:2146-2150 | 25 m hop and dash only; no rollback or Bank case. |
| 91 | T2 2x/5x sustained speedhack clamped; 250 ms spike no kick | PARTIAL | Lane:2151-2162 | Spike tested; no sustained speedhack case. |
| 92 | T3 z=40 from personal lane snaps to 0 | PARTIAL | Lane:2133-2136 | Tests z=10. |
| 93 | T4 hover and infinite jump: Slam/CollectPod rejected, snapped down | PARTIAL | Lane:2164-2168 | Only the flag is asserted. |
| 94 | T5 noclip past vine/boss stays clamped; far CutBatch dropped | DONE | Lane:1948-1955, 1994-2003 | |
| 95 | T6 kill aura: 50 batches/s, bad indices, 0 extra damage | PARTIAL | Lane:1931-1940, 1956-1959 | Bucket and index helpers only; `onCutBatch` not driven. |
| 96 | T7 payload fuzzing dropped without errors | DONE | RG:177-210 | |
| 97 | T8 double hero placement, double code, double-spend summon, 3x receipt | PARTIAL | Feat/BasePlots.luau:227-228; Feat/Meta.luau:462; Feat/Receipts.luau:267-272 | No double-spend summon test. |
| 98 | T9 restricted Crystal summon / scroll buy rejected | PARTIAL | Feat/Summon.luau:588-592 | Only the Elixir case is asserted. |
| 99 | T10 honeypot remote triggers dry-run enforcement | PARTIAL | Enf:126-128 | Calls `strike` directly, not the remote. |
| 100 | `rojo build` 0, `selene` 0, no legacy `wait`/`spawn`/`delay` | DONE | run for this audit (see top) | |
| 101 | Studio backdoor scan reports 0 foreign scripts | STUDIO-ONLY | | See row 84. |
| 102 | Live playtest: `SELFTEST OK`, 10 attacks pass, 0 rubber-banding | STUDIO-ONLY | | Play in Studio, read Output, walk/jump/dash/morph. |
| 103 | Server Heartbeat <= 8 ms | STUDIO-ONLY | | MicroProfiler with several players; read the `Lane` label. |
| 104 | 250-300 ms RTT players never kicked or banned | STUDIO-ONLY | margins at Eco:466-476 | Run the network simulator at 300 ms. |
| 105 | Sync docs | PARTIAL | docs/security/remote-audit.md:36-41 | Stale: says Slam unwrapped and MovementGuard not wired. |
| 106 | Security Hardening Report (vectors, Heartbeat overhead) | MISSING | docs/security has only remote-audit.md | |
| 107 | Checklist item to enable `Players.BanningEnabled` | PARTIAL | docs/process/launch-checklist.md:12 | Points at a non-existent `Eco` key; it is a property on the `Players` service in Studio. |

Not auditable from the repo, so not counted: model routing per wave, single-writer Studio MCP, "no Opus subagents", run non-stop, commit after each wave (history shows two anti-cheat commits, 663de52 and 0e43ce8, not four).

## Top 10 gaps by player impact

1. **Free-model backdoor scan not recorded** (rows 84-86, 101). One hidden script can wreck every server. Run it before launch.
2. **`BanningEnabled` instruction is wrong** (row 107). If the property stays off, `BanAsync` fails and cheaters are only kicked, then rejoin.
3. **Airtime trusts the client state** (rows 30, 32, 51). Hovering and grounded Slams are possible; others see it. Previously accepted as a risk; a raycast check was tried and reverted for rejecting honest pods.
4. **No force-down on fly** (row 35). A flagged flyer stays in the air until kicked.
5. **No repeat-kick ban** (row 77). Kicked exploiters come straight back.
6. **High-ping behaviour never measured** (rows 102-104). Honest mobile players would feel any false snap or kick first.
7. **Restricted-market Trait Scrolls not blocked server-side** (row 68). A policy compliance problem.
8. **Teleport ceiling and `dt` differ from spec** (rows 19-24). Flat margin is 3 m instead of 12 m; check against the lag test in item 6 before changing.
9. **Unwrapped `CutBatch`, `Recall`, `CollectPod`** (rows 2, 12). Junk floods are not rate-limited by the guard or struck.
10. **No swept noclip raycast or gravity check** (rows 39, 44). Low: the x clamp and z lock already cover progress.
