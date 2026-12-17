# 08 · Live Ops and Events

Part of the [GDD master](00-master.md). Sources: `docs/research/launch-2026-12.md`, `market-2026-12.md`, `complaints-offers-2026-12.md`.

## Recurring events

| Event | When | What | Basis |
|---|---|---|---|
| Mega-Pod escort | every 15 min **[TUNE]**, 90 s | shared lane, carry a pod home, same reward for everyone | round 1; co-play days are a ranking signal |
| Blood Bloom weather | every 60 min **[TUNE]**, 5 min | Shiny chance ×3 | Grow a Garden weather (Gold 1% ×20, Rainbow 0.1% ×50). Saturday update 1, not V1 |
| Admin Abuse | Saturday, 30 min before the update | developer-triggered +4 server luck (additive, so base luck 1 becomes 5), Mega-Pods every 5 min | Steal a Brainrot, Grow a Garden. Caution: only 11% of GAG players liked its December admin event, so keep it short and generous |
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

Event state comes from one DataStore key, `LiveOps/Schedule`, read at server start and every 5 min inside `pcall`. The developer edits it through Open Cloud. The key holds a list of `{eventId, startUtc, endUtc, minSchemaVersion, params}`. `params` may only use the keys defined in `src/shared/Config/Events.luau`: `yieldMult`, `luckAdd`, `hazardEnabled`, `shinyMult` (Blood Bloom = 3), `lightRadius` (darkness, week 1), and `enabledFeatures` (a list of pre-built feature flags such as `daily_shop`, `season_pass`, `boss_rush`). The same key also holds `codes: [{code, gems, expiresUtc}]`, so codes need no publish. Missing keys take the defaults in `Events.luau`; a server older than `minSchemaVersion` ignores the event; a failed read keeps the last good schedule and logs `liveops_fetch_fail`. New content (heroes, zones) still needs a publish; switching events on and off does not.

Why a weekly plan is possible for one developer: GAG and SAB have about 12 developers each. Every **Code** item above is built before launch (M5) and only switched on later, so launch weeks need only config rows plus fixes.
