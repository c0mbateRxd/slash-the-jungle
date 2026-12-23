# Ship-readiness report (2026-12-23)

Final pass P0 to P8. Every number below was measured in Studio on the dev place (desktop, plus the Device Simulator for the phone layout) or by `tools/econ_sim.py`. Tags: **measured**, **simulated**, **UNVERIFIED** (not checked yet).

## Verdict
The code can ship to a **private soft launch**. A public launch is blocked by the owner steps listed below: no ear-check of the sounds, no real-phone frame time.

## Gates (last run 2026-12-23)
| Check | Result |
|---|---|
| `selene src` | 0 errors, 0 warnings (measured) |
| `rojo build` | ok (measured) |
| `econ_sim.py --test` | ok (simulated) |
| Server `SELFTEST` in a playtest | OK (measured) |
| Console errors or warnings, client and server, in a lane run | 0 (measured) |

## What the pass changed
| Phase | Change | Proof |
|---|---|---|
| P1 feel | blade_dmg0 30, swing_base 2.5, width_every 4 | clear 10 m at Blade 0: 11.6 s, was 21.8 s (simulated); about 1 m/s live (measured) |
| P2 map | hub arch removed, stone threshold, wood bank deck, straw dojo mat, green two-tone vines | desktop and phone captures |
| P3 rigs and VFX | larger hero torso, eye catch-light; blade swings only on real targets (`LaneView.onSwing`) | 0 tilted frames idle in the hub, 164 while cutting (measured) |
| P4 audio | 23 cues on official Roblox, ProSoundEffects and APM ids | 22/22 unique ids load (measured); list in `docs/audio-cues.md` |
| P5 UI | Invite moved into the hub menu row | phone (Galaxy A06, 705x338): HUD ends at 22% of height, every touch target at least 44 px (measured) |
| P6 security | fuzz of all 42 remotes; `rollOne` contract fix; `upgrade_buy` analytics | 6,174 hostile calls plus a 600-message CutBatch flood: 0 errors, 0 currency change, no lockout (measured) |
| P7 cleanup | scratch outputs removed, LaneView constants moved to Theme, stale notes resolved | 0 unreferenced modules |
| P8 performance | see below | |

## Performance (desktop Studio, 1 player, cutting in zone 1; measured)
| Metric | Value | Budget |
|---|---|---|
| Frame time p50 / p95 / p99 | 16.6 / 17.8 / 18.2 ms (vsync 60 fps) | 16.7 ms |
| Render CPU / GPU | 3.9 / 2.1 ms | |
| Client script heartbeat | 0.48 ms | |
| Server heartbeat / physics | 0.07 / 0.00 ms | |
| Network while cutting | 0.8 kbps down, 3.6 kbps up | |
| Workspace parts / instances | 1,350 / 2,193 | |
| Active particle emitters | 2 (was 42) | |
| Pooled hero rigs | 16 (14 parked at y = -5000, skipped by the update loop) | |

Phone frame time is **UNVERIFIED**. The simulator checks layout only; measure on a real low-end Android with the MicroProfiler.
Server load with 12 players is **UNVERIFIED**. Studio MCP can only start one player.

## Owner steps before a public launch
1. ~~**Products.**~~ Done 2026-12-23: 6 passes and 12 products created over Open Cloud; ids in `src/shared/Config/Products.luau`; 18/18 verified on sale at the listed prices (GetProductInfo). Still to do: one Studio test purchase (free) to see the grant land, and pass icons (all use the default icon now).
2. **Sounds.** Ear-check the cues in `docs/audio-cues.md`; they were picked by description. Swap any id that sounds wrong.
3. **Real phone.** Play one delve on a low-end Android phone; frame time should stay under 33 ms.
4. **Auto-Delve.** It is off for launch (GDD 00). To turn it on later, add `"auto_delve"` to `enabledFeatures` in the `LiveOps/Schedule` DataStore entry (or in `src/shared/Config/Events.luau` for the default).
5. **Publish.** File > Publish to Roblox. Keep Game Settings > Security > "Enable Studio Access to API Services" on, so DataStores work in Studio tests.

## Known risks (accepted)
- **Client-owned Humanoid state** (server review #5): a modified client can skip the jump for pods and Slam. It mints nothing beyond what an honest player earns at the same x. A server-side height check was tried and reverted, because replication lag would eat honest pods. The fix is Roblox Server Authority.
- `session_start` analytics is not logged yet: it needs a days-since-last-visit field (review #7).
- Friend lookups run on every join (review #11); they could strain the request budget in full join waves.
- Five `shortcut:` notes remain. Each is a real V1 limit: event luck in the shop and summon panels, the vine tilt tween, the leaderboard save timer, and the Shiny rate.
