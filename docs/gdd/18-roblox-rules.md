# 18 · Roblox Rules and Compliance

Part of the [GDD master](00-master.md). Distilled from [roblox-rules-2026-12.md](../research/roblox-rules-2026-12.md) for our passes, products, summons, offers ([05](05-monetization.md), [06](06-ux-hud-offers.md), [08](08-liveops-events.md), [09](09-tech-architecture.md), [13](13-toolchain.md)), and `src/shared/Config/Economy.json`.

## Conflicts

1. **Under-13 prompt gating on Keep Loot and Starter Pack (05, 06):** `roblox-rules-2026-12.md` states that Keep Loot (29 R$) and Starter Pack (49 R$) prompts should be hidden or age-gated for under-13 accounts (`UNVERIFIED`, no direct Roblox policy URL in the research file). In `06-ux-hud-offers.md`, Keep Loot appears on every out-of-Spore screen with `bag > 0` and Starter Pack opens after the zone 1 boss with no age check, gating only `ArePaidRandomItemsRestricted`. **Decided 2026-12-20 by the owner: no age gate.** Both prompts stay visible to all ages (the gating rule is UNVERIFIED); revisit only if an official Roblox policy page requires it.
2. **RTBF key pattern (`09-tech-architecture.md` vs `roblox-rules-2026-12.md`):** `09` uses `u_<UserId>` in `ProfileStore`, while the research doc cites `User_{UserId}` ([RTBF docs](https://create.roblox.com/docs/cloud-services/data-stores/right-to-be-forgotten)). Automated RTBF accepts any static `{UserId}` template, so `u_{UserId}` works only if configured explicitly in Creator Hub instead of the default `User_{UserId}` (`UNVERIFIED` until tested in Creator Hub). M4 leaderboard `OrderedDataStore` keys must also use `u_{UserId}`.
3. **Rewarded video Keep Loot (`05`, `13`):** Rewarded video rewards must be a Developer Product rather than a direct grant and must use Roblox's native Rewarded Video API ([rewarded video docs](https://create.roblox.com/docs/en-us/production/promotion/rewarded-video-ads.md), [sharklio](https://sharklio.com/academy/monetization/how-roblox-developers-make-money)). Free Keep Loot is deferred past V1, so there is no V1 conflict, but the later update must use an ad-backed Developer Product.

## Maturity questionnaire and takedown risks

- Maturity and Compliance Questionnaire (`M5`, Creator Hub): submit before public launch and before September 30, 2026, when unrated experiences become unplayable to everyone except the developer ([immersive-ads](https://create.roblox.com/docs/production/monetization/immersive-ads), [unrated-games](https://www.ofzenandcomputing.com/roblox-disabling-unrated-games)).
- Questionnaire answers (`M5`, Creator Hub): target **9+** with content descriptor "Mild fantasy violence" (cartoon vine cutting, thorn waves, hanging thorns, boss battles; no realistic blood, gore, sexual content, or adult language) (`UNVERIFIED`, rating not yet assigned).
- IP collision check (`M3`, `src/shared/Config/Heroes.luau`): heroes use original archetypes only. Search every hero name against Google and the top 10 anime game wikis before shipping to avoid DMCA takedowns ([03](03-heroes-summons.md), [transparency](https://corporate.roblox.com/transparency)).
- Studio-only assets (`M2-M4`, `ReplicatedStorage.Assets`, `src/shared/Config/Sounds.luau`): build models from Roblox Parts/Neon, `generate_mesh`, and Creator Store assets; import no external Blender meshes in V1 ([safety-snapshot](https://about.roblox.com/zh-hant/newsroom/2026/03/safety-snapshot-march)).
- UI accessibility (`M2`, `src/client/Theme.luau`, `src/client/Hud.luau`): keep touch targets `>= 44 px` with `>= 8 px` spacing, text `>= 16 px`, and contrast `>= 4.5:1` via `Color3:GetContrastRatio` ([immersive-ads](https://create.roblox.com/docs/production/monetization/immersive-ads)).

## Paid random items and regional rules

`PlayerData.luau` calls `PolicyService:GetPolicyInfoForPlayerAsync()` on join inside `pcall` and fails closed, treating errors as `ArePaidRandomItemsRestricted = true` (`M4`, `src/server/Data/PlayerData.luau`; [paid-random-items](https://create.roblox.com/docs/production/monetization/paid-random-items)). This covers Korea and any other restricted region without hard-coding country lists ([zehn-studio26](https://zehn-studio26.com/news/paid-random-items-odds-disclosure)).

| Item / system | Unrestricted behavior | Restricted (`ArePaidRandomItemsRestricted`) | Milestone | Satisfied by |
|---|---|---|---|---|
| Crystal packs (79-1,599 R$), Trait Scrolls (99/399 R$) | Shown in Shop and Summon strip | Hidden in Shop and Summon; `Summon` rejects Crystals server-side | M4 | `src/server/Summon.luau`, `src/client/Panels/Shop.luau`, `src/client/Panels/Summon.luau` |
| Lucky Summoner (449 R$), Luck potions (99/199 R$), Server Luck (199 R$) | Shown in Shop; cards show top odds with and without boost | Hidden in Shop | M4 | `src/server/Economy.luau`, `src/client/Panels/Shop.luau` |
| VIP pass (299 R$) | `1.5×` luck, `+25%` playtime Gems, `150` daily Gems, chat tag | Gives `+25%` coins (`vip.restricted_coin_mult = 1.25`) instead; card states this before buy | M4 | `src/shared/Config/Economy.json`, `src/server/Economy.luau`, `src/client/Panels/Shop.luau` |
| Starter Pack (49 R$) | Grants Kaida Emberfang + `500` Crystals | Grants Kaida Emberfang only (deterministic); card states this before buy | M4 | `src/server/Receipts.luau`, `src/client/Panels/Shop.luau` |
| Non-random passes & Keep Loot | `2× Amber` (399 R$), `+1 Squad Slot` (299 R$), `Deep Lungs` (199 R$), `Skip Summon` (99 R$), `Keep Loot` (29 R$) | Same; non-random items stay visible | M4 | `src/server/Receipts.luau`, `src/client/Panels/Shop.luau` |
| Daily Shop (Gems only) | 1 Trait Scroll (150), `+50%` potion (300), 1 summon (45), featured Epic (800) | Same; Gems come from unpaid gameplay only | M5 | `src/client/Panels/DailyShop.luau`, `src/server/Economy.luau` |

## Odds disclosure

- Summon panel (`M3`, `src/shared/SummonOdds.luau`, `src/client/Panels/Summon.luau`): display numerical percentages summing to `100%` before every Gem or Crystal roll: all 5 rarities (`Economy.json` `odds`), per-hero share, Shiny (`1%`, or `3%` during Blood Bloom), and pity counters (`50` Legendary, `400` Mythic). No empty outcomes ([weekly-recap-may-25-29-2026](https://devforum.roblox.com/t/weekly-recap-may-25-29-2026/4659481), [global-odds-disclosure](https://ualedger.com/blog/posts/change-log-roblox-global-odds-disclosure-korea-2026)).
- Trait rolls (`M3`, `src/shared/SummonOdds.luau`, `src/client/Panels/Traits.luau`): display all 6 trait percentages (`40 / 30 / 20 / 9 / 0.9 / 0.1%`) and the `1,500` Rootborn pity counter before spending a Trait Scroll ([weekly-recap-may-25-29-2026](https://devforum.roblox.com/t/weekly-recap-may-25-29-2026/4659481)).
- Live modifiers (`M3`, `M5`, `src/server/LiveOps.luau`, `src/client/Panels/Shop.luau`): update displayed odds live when `FinalLuck` (cap `10.0`), Blood Bloom (`shinyMult = 3`), or Daily Shop summon rolls are active; show base and boosted odds on luck product cards ([weekly-recap-may-25-29-2026](https://devforum.roblox.com/t/weekly-recap-may-25-29-2026/4659481)).

## Honest offers, under-13 limits, and rewarded ads

- Live Robux prices (`M4`, `src/shared/Config/Products.luau`, `src/client/Panels/Shop.luau`): fetch `PriceInRobux` via `MarketplaceService:GetProductInfoAsync()` so regional pricing and Managed Pricing discounts match the buy prompt. State exact grants and non-refundable status ([monetization-guide](https://bloxhq.org/guides/roblox-monetization-guide), [game-passes-vs-products](https://rbblox.com/en/blog/roblox-game-passes-vs-developer-products), [managed-pricing](https://zehn-studio26.com/news/roblox-funded-discounts-creators-paid-full)).
- Honest timers and caps (`M4`, `src/server/Economy.luau`, `src/client/Panels/Shop.luau`): `StarterPack.shownUtc` drives a real 24 h countdown (no reset timers). Grey out Luck potions and Server Luck when more than `45` min remain (`60` min cap) ([monetization-guide](https://bloxhq.org/guides/roblox-monetization-guide)).
- No pop-up spam (`M4`, `src/shared/OfferRules.luau`, `src/client/Hud.luau`): `OfferRules.canShow` blocks offer cards while in the lane or over another open card. Red dots appear only for free claims and unread update notes ([monetization-guide](https://bloxhq.org/guides/roblox-monetization-guide)).
- FTUE and under-13 chat (`M2-M4`, `src/client/Hud.luau`, `src/server/Economy.luau`): keep FTUE steps `1..8` free of paywalls and modal walls. The VIP `TextChatService` tag is cosmetic only, so U9/U13 chat filters never block play ([age-verification-guide](https://sportsrant.indiatimes.com/gaming/roblox-age-verification-guide-chat-voice-safety-explained-679071.html), [clip.dor.gg](https://clip.dor.gg/en/blog/roblox-age-verification), `UNVERIFIED` for exact age-group check).
- Rewarded video ads (`M5+`, Creator Hub, `src/client/Hud.luau`, `src/server/Receipts.luau`): disabled in V1. Post-launch free Keep Loot requires a completed Maturity questionnaire, 13+ ID-verified owner with 2FA, `>= 2,000` monthly unique visitors, Roblox's native Rewarded Video API, a Developer Product reward, and hiding prompts from under-13 players ([rewarded-video-ads](https://create.roblox.com/docs/en-us/production/promotion/rewarded-video-ads.md), [immersive-ads](https://create.roblox.com/docs/production/monetization/immersive-ads), `UNVERIFIED` for visitor count).

## Data and RTBF

- ProfileStore keys (`M4`, `src/server/Data/PlayerData.luau`, `src/server/Data/DataSchema.luau`, Creator Hub): store player profiles in DataStore `PlayerData` under `u_<UserId>` (`SchemaVersion = 1`). Register the `u_{UserId}` pattern in Creator Hub RTBF settings and use `u_{UserId}` in any M4 leaderboard `OrderedDataStore` ([RTBF docs](https://create.roblox.com/docs/cloud-services/data-stores/right-to-be-forgotten), `UNVERIFIED` until tested in Creator Hub).
- Receipt idempotency (`M4`, `src/server/Receipts.luau`, `src/server/Data/PlayerData.luau`): keep a 50-ID `PurchaseIdCache` and wait up to `15 s` (`receipt_wait_s`) for `LastSavedData` before returning `PurchaseGranted`, preventing double grants or lost purchases.

## Verification gates by milestone

1. **M2:** `Theme.luau` contrast ratio `>= 4.5:1`, touch targets `>= 44 px` in phone emulator, font `>= 16 px`, zero paywalls in FTUE steps `1..6`.
2. **M3:** `SummonOdds.selfTest()` passes at luck `1/5/10/50` (sums to `1`, pity at `50/400/1500`); Summon and Trait panels read `SummonOdds` directly; `Heroes.luau` names pass IP check.
3. **M4:** `OfferRules` self-test confirms no offer in the lane; restricted-flag test hides all paid random items and strips Crystals from Starter Pack and luck/Gems from VIP; Shop displays live `GetProductInfoAsync` prices; `u_{UserId}` RTBF template registered in Creator Hub.
4. **M5:** Maturity and Compliance Questionnaire submitted in Creator Hub before public launch; `DailyShop.luau` and `LiveOps.luau` (Blood Bloom) update live odds; Rewarded Video remains off until `>= 2,000` monthly visitors and 13+ gating are verified.
