# 08 · Live Ops and Events

Part of the [GDD master](00-master.md). Sources: `docs/research/launch-2026-12.md`, `market-2026-12.md`, `complaints-offers-2026-12.md`.

## Recurring events

| Event | When | What | Basis |
|---|---|---|---|
| Mega-Pod escort | every 15 min **[TUNE]**, 90 s | shared lane, carry a pod home, same reward for everyone | round 1; co-play days are a ranking signal |
| Blood Bloom weather | every 60 min **[TUNE]**, 5 min | Shiny chance ×3 | Grow a Garden weather (Gold 1% ×20, Rainbow 0.1% ×50). Saturday update 1, not V1 |
| Admin Abuse | Saturday, 30 min before the update | developer-triggered +4 server luck (additive, so base luck 1 becomes 5), Mega-Pods every 5 min (event param `megapodIntervalS` 300) | Steal a Brainrot, Grow a Garden. Caution: only 11% of GAG players liked its December admin event, so keep it short and generous |
| Player-count codes | at 1K, 10K, 50K, 100K concurrent | Gem codes | APL |

## Weekly update (Saturday 20:00 UTC)

Ship every week, from week 1; daily hotfixes in the first 4 weeks (APL shipped 10 updates in 30 days). The bracket tag in the title changes each update (`[⚔️ZONE 3]`), while the name stays fixed (Roblox warns against frequent renames).

| Week | Content (**C** = config rows only; **Code** = new code, built and tested before launch week, hidden behind a flag) |
|---|---|
| 1 | **C** Zone 3 rows + 2 hero rows; **Code** (pre-built in M5): darkness light radius, Blood Bloom weather |
| 2 | **C** 3 heroes; **Code**: daily shop |
| 3 | **C** 2 heroes; **Code**: season pass (4 weeks) |
| 4 | **C** Zone 4 rows; **Code**: aerial crystals, Rebirth shrine milestones |
| 5 | **C** event zone rows + Rootgod rarity row |
| 6 | **C** Zone 5 rows; **Code**: boss rush |

Warnings from the research:
- Content droughts kill games: "PS99 has been ABANDONED"; Grow a Garden reviews say "nothing to do".
- A too-fast cadence also hurts: Sol's RNG's updates every few days are blamed for halving its players.
- Weekly is the cadence of GAG and SAB, the two biggest games of 2025.

## Event switching without republishing

Event state comes from one DataStore key, `LiveOps/Schedule`, read at server start after a random 0–120 s (defaults from `Events.luau` until then) and every 10 min plus a random 0–120 s per server, and kept under 2 KB, so 8,000 servers read about 1.5 MB a minute from the one key (Roblox's per-key read limit is 25 MB a minute, checked 18 Dec 2026; above 10K CCU, revisit) inside `pcall`. The developer edits it through Open Cloud. The key (DataStore `LiveOps`, key `Schedule`) holds `{events = [{eventId, startUtc, endUtc, minPlaceVersion, params}], codes = [{code, gems, expiresUtc}], notes = {version (integer), text}, enabledFeatures = ["blood_bloom", "daily_shop", …]}`; `enabledFeatures` is top-level, so a feature stays on without a dummy event. Scheduled events are written at least 15 min before `startUtc` (a later write takes effect within 12 min); each server arms a timer for the exact start, so servers switch together. `params` may only use the keys defined in `src/shared/Config/Events.luau`: `yieldMult`, `luckAdd`, `shinyMult` (Blood Bloom = 3), `megapodIntervalS` (Admin Abuse = 300); each must be a number, or the entry is dropped with a `warn()`. `codes` with `expiresUtc` 0 or missing never expire. Clients compute Blood Bloom's window themselves (`GetServerTimeNow() % 3600 < 300` while `blood_bloom` is enabled). Darkness reads its radius from `Economy.json` `darkness` and is switched on by the `darkness` feature flag. Codes need no publish. Missing keys take the defaults in `Events.luau`; a server whose `game.PlaceVersion` is below `minPlaceVersion` ignores the event; overlapping events add `luckAdd` and multiply `yieldMult` and `shinyMult` (the product of scheduled `shinyMult` values is then compared with Blood Bloom's 3, and the larger is used); the shortest `megapodIntervalS` wins; codes are matched case-insensitively; a failed read keeps the last good schedule; the server writes a `warn()` line per failure (not an analytics event) and an error-level line at 3 in a row; one bad `events` entry (`eventId` not a string, `startUtc`/`endUtc` not numbers, or `endUtc` ≤ `startUtc`) is dropped with a `warn()` and the rest is kept; it logs `liveops_fetch_fail`. New content (heroes, zones) still needs a publish; switching events on and off does not.

Why a weekly plan is possible for one developer: GAG and SAB have about 12 developers each. Week 1 ships zone 3 rows only (data, simulated in M4). Week 1–2 **Code** items are M5, built after the soft-launch D1 gate and switched on by schedule. Weeks 3–6 code items are specified in this file before week 1 ships and built at least 2 weeks before their Saturday; until specified they are out of the V1 build.

## Specs of the pre-built features (numbers in `economy.json`)

| Feature | Rule |
|---|---|
| Blood Bloom | while `blood_bloom` is in `enabledFeatures`: the first 5 min of every UTC hour (same moment on every server), `shinyMult` 3 (Shiny 1% → 3%), red sky, live odds show it (`SummonOdds.shinyChance(shinyMult)`). A scheduled event entry with `params.shinyMult` applies for its whole `[startUtc, endUtc]`; when both apply, the larger `shinyMult` is used, never the product |
| Darkness (zone 3) | the lane beyond 200 m is dark outside a light circle of 30 studs, +5 studs per Legendary or better hero in the squad; drawn as one full-screen ImageLabel with a radial cut-out (0 extra draw calls in the world) |
| Daily shop | 4 fixed slots, same for every player, refresh 00:00 UTC, paid in Gems only: 1 Trait Scroll 150, +50% luck potion 300, 1 summon 45 (rolls at once with the player's current luck and pity, like a Gem summon), the featured Epic hero of the day 800 (greyed out, and rejected by the server without spending Gems, if the player already has its non-shiny copy at 5 stars, or holds 100 heroes without it; the potion slot adds 15 min to `Potions.luck50` like the Robux potion; the potion slot is rejected the same way; the potion slot is greyed out under the same rule as the Robux potions in 05: more than 45 min left, or luck at the cap) (`epicIds[(floor(utcSeconds / 86400) mod #epicIds) + 1]`, with `epicIds` sorted by heroId). Bought with `BuyDailyShop {slot}`; each slot once per UTC day (`DailyShop` in the save) |
