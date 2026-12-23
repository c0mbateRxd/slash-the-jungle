# Remote audit

Every client-to-server remote, the schema `RemoteGuard.wrap` enforces, and what is left open. Limits come from `Economy.json` `anticheat`. A bad payload is dropped and costs one `bad_payload` strike (weight 3, kick at 6, decay 0.25/s). Wrapped remotes also share a per-remote bucket (20/s, burst 40 unless listed) and a per-player global bucket (80/s, burst 160); going over the rate drops the call without a strike.

| Remote | Schema | Handler rate | Ownership / race notes | Gaps |
|---|---|---|---|---|
| CutBatch | table | 20/s guard, then token bucket in Lane | server position, swing tokens, Spore | none |
| Slam | not wrapped (Combat connects it to Lane) | cooldown in Lane | server position | not in this task's file list |
| CollectPod | `{ index: int >= 1 }` | 5/s | server position, airborne, not flying | airborne comes from the client's Humanoid state |
| Recall | table (optional) | 5/s | server owns the teleport | none |
| Ultimate | no args | 1 per MIN_INTERVAL_S | charge is server state | none |
| BuyUpgrade | string, string | 5/s | server prices, `>=` compare | none |
| Rebirth | no args | 5/s | server cost and state | none |
| AutoDelve | `{ on: boolean }` | Lane / handler | server owns mode | none |
| SetSquad | table | 5/s | `validSquad` checks uids against owned heroes | none |
| MarkHeroSeen | table, max `mark_seen_max` keys | 2/s | cosmetic flag only | none |
| RollTrait | int uid >= 0 | 2/s | needs a scroll; `PendingTrait` blocks a second roll | none |
| ConfirmTrait | boolean | 2/s | needs `PendingTrait` | none |
| Summon (function) | string, int >= 1 | 2/s | spends currency before the roll; returns `{ ok = false, err = "invalid" }` on a reject | none |
| Claim | string, or table | 5/s per listener | two listeners (Meta `login`, Summon `free_summon`); each has its own bucket name, one strike per bad call (deduped) | none |
| RedeemCode (function) | string <= `code_max_len`, or `{ code }` | 0.5/s | code redeemed once per profile | rejected call returns `{ ok = false, err = "rate_limit" }` |
| UpdateSetting | key/value, or `{ key, value }` | 5/s per key | `isValidSetting` allow-list | none |
| KeepLoot | string, or `{ choice }` | 5/s | Robux grant only through `ProcessReceipt` | none |
| ClientEvent | string, number or string (optional) | 3 listeners (Meta, Summon, Ftue) | `ftue_step` must be exactly next; `offer_buy` ignored | three listeners share one payload; each applies its own kind filter |
| BuyDailyShop | `{ slot: int >= 1 }` | 2/s | once per UTC day per slot | none |
| PlaceHero | int slot >= 1, int uid >= 0 | 5/s | `placeError` checks ownership | none |
| UnlockPlot | int slot >= 1 | 5/s | slots unlock in order, `>=` Coins | none |
| MegaPodAction | `{ action: string, index: int >= 0 }` | `megapod_actions_per_s` | server front index, reach, swing token | none |
| BuyPet | string <= `code_max_len` | `pets.buy_per_s` | Gems compared with `>=` | none |
| EquipPet | int uid, boolean | `pets.equip_per_s` | uid must be owned | none |
| RerollPet | int uid | `pets.reroll_per_s` | Amber cost grows per reroll | none |
| PerfReport | not wrapped (DevPerf) | 1 per RATE_LIMIT_S, own sanitiser | telemetry only | DevPerf.luau is not in this task's file list |
| AdminGrantCurrency, UnlockAllHeroes, SkipZoneBoss | honeypot, any args | n/a | no client code fires them | a call is a ban (24 h, 7 d, then permanent; Studio prints a dry run) |

## Not wired yet

- A flagged flyer who is off the ground is moved back to the last position the server saw them standing.
- `kick_ban_count` kicks inside `kick_ban_window_s` ban the player (Studio prints a dry run). This needs `Players.BanningEnabled`.
- `Enforcement.strike(player, "bad_currency")` is a ban trigger, but no currency code calls it yet.
- Silent strikes print one throttled line instead of a `Telemetry.log` call: Telemetry has no anti-cheat event and its self-test pins the event count at 16.
- The rate caps drop calls silently. A flood costs nothing but the dropped calls.
- RemoteGuard cannot see remotes that Combat and DevPerf connect on their own.
