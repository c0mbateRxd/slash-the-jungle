# 08 · Live Ops and Events

Part of the [GDD master](00-master.md). Sources: `docs/research/launch-2026-12.md`, `market-2026-12.md`, `complaints-offers-2026-12.md`.

## Recurring events

| Event | When | What | Basis |
|---|---|---|---|
| Mega-Pod escort | every 15 min **[TUNE]**, 90 s | shared lane, carry a pod home, same reward for everyone | round 1; co-play days are a ranking signal |
| Blood Bloom weather | every 60 min **[TUNE]**, 5 min | Shiny chance ×3 | Grow a Garden weather (Gold 1% ×20, Rainbow 0.1% ×50). Saturday update 1, not V1 |
| Admin Abuse | Saturday, 30 min before the update | developer-triggered server luck ×5, a Mega-Pod rain | Steal a Brainrot, Grow a Garden. Caution: only 11% of GAG players liked its December admin event, so keep it short and generous |
| Player-count codes | at 1K, 10K, 50K, 100K concurrent | Gem codes | APL |

## Weekly update (Saturday 20:00 UTC)

Ship every week, from week 1; daily hotfixes in the first 4 weeks (APL shipped 10 updates in 30 days). The bracket tag in the title changes each update (`[⚔️ZONE 3]`), while the name stays fixed (Roblox warns against frequent renames).

| Week | Content (all as config rows, no logic changes) |
|---|---|
| 1 | Zone 3 (darkness: hero light radius matters) + 2 heroes + Blood Bloom weather |
| 2 | 3 heroes + daily shop |
| 3 | Season pass (4 weeks) + 2 heroes |
| 4 | Zone 4 (aerial crystals) + Rebirth shrine milestones |
| 5 | Event zone (limited, 1 week) + Rootgod tier |
| 6 | Zone 5 + boss rush |

Warnings from the research:
- Content droughts kill games: "PS99 has been ABANDONED"; Grow a Garden reviews say "nothing to do".
- A too-fast cadence also hurts: Sol's RNG's updates every few days are blamed for halving its players.
- Weekly is the cadence of GAG and SAB, the two biggest games of 2025.

## Event switching without republishing

Event state comes from one DataStore key, `LiveOps/Schedule`, read at server start and every 5 min. The developer edits it through Open Cloud. The key holds `{eventId, startUtc, endUtc, params}` using only the 6 event options in ZoneConfig (yield ×, luck ×, hazard on/off, mutation weight, light radius, gravity). New content (heroes, zones) still needs a publish; switching events on and off does not.
