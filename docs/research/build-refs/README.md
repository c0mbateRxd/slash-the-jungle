# Build references (collected 2026-12-18)

These are the reference shelf for builders, collected by 8 web workers: Gemini ×5, OpenCode Zen DeepSeek and MiMo, and OpenCode Zen Hy. Each file lists the source URL, its type, a trust rating and the exact API facts it gives. Anything a worker could not confirm is marked UNVERIFIED in that file, and each file ends with a "Gaps" list.

All 151 unique URLs were checked by HTTP on 18 Dec 2026, with these results:
- 132 load.
- 17 `create.roblox.com/docs/reference/engine/classes/*` pages (for example Humanoid, Workspace and MarketplaceService) return 502 to curl even on a slow retry. That is a server-side rendering limit, and the pages exist; open them in a browser.
- The Creator Store Terms help article returns 403 to bots.
- The bare `apis.roblox.com` host is a base URL, not a page.

| File | Covers | Links |
|---|---|---|
| [data.md](data.md) | ProfileStore API (OnSave, OnAfterSave and LastSavedData confirmed), receipt pattern, DataStore limits, BindToClose, attributes | 15 |
| [money.md](money.md) | ProcessReceipt, passes, products, paid-random-items rules, PolicyService, Analytics events, icon and thumbnail specs, DevEx | 23 |
| [input.md](input.md) | Input Action System, PlaneConstraint and 2D physics, Scriptable camera, Humanoid states, safe insets, UIScale, text size | 22 |
| [perf.md](perf.md) | Pooling (PartCache, BulkMoveTo), phone budgets, MicroProfiler, streaming, particles, BillboardGui cost, sound groups and ducking | 22 |
| [netsec.md](netsec.md) | Server-side position and hit checks, rate limits, Remote vs UnreliableRemote, network ownership, exploit patterns | 33 |
| [art.md](art.md) | Part-built R6 rigs, Motor6D, Animator, Animation Editor, Beams and Trails, Highlight, flipbooks, asset licensing | 28 |
| [ui.md](ui.md) | TextChatService chat tags, layouts, rich text, number formatting, Rojo 7 project format, example repos | 23 |
| [liveops.md](liveops.md) | Schedule polling, MessagingService, Open Cloud DataStore, MemoryStore, codes, badges, Studio-only settings | 19 |

## Which build module reads which file

Item numbers refer to [the build design](../../designs/slash-the-jungle-v1.md).

| Build item | Read |
|---|---|
| 1 `default.project.json` | ui.md (Rojo `$properties`), liveops.md §9 (settings Rojo cannot set: `Players.MaxPlayers` and avatar settings go in the M1 Studio checklist; ui.md's claim that Rojo can set MaxPlayers is wrong, because the property does not serialize) |
| 6–8b `Formulas`, `SummonOdds`, `Format`, `OfferRules` | money.md (odds display rules), ui.md (number formatting) |
| 9 `Remotes` | netsec.md (Remote vs UnreliableRemote, payload checks) |
| 10–12 `ProfileStore`, `DataSchema`, `PlayerData` | data.md |
| 13–14 `Lane`, `Combat` | netsec.md, input.md (Humanoid states, jump) |
| 15–17 `Economy`, `Summon`, `Receipts` | money.md, data.md (receipt pattern) |
| 18 `LiveOps`, `MegaPod` | liveops.md |
| 19 `Telemetry` | money.md (AnalyticsService) |
| 21 `Input` | input.md |
| 22 `Pools`, `Fx`, `LaneView`, `Audio` | perf.md, art.md |
| 23 `Hud` | ui.md, input.md (safe insets, text size), money.md (odds display) |
| Heroes and art (GDD 12) | art.md |

## Corrections these references forced (applied 2026-12-18)

- The 60 s in-experience purchase rule covers Limiteds only, so no Robux button waits (GDD 06).
- ProfileStore's `OnSave` and `OnAfterSave` exist. The module has no version string, so vendor it from a pinned commit (GDD 09).
- `Workspace.PlayerScriptsUseInputActionSystem` is an `Enum.RolloutState` (GDD 09).
