# 10 · Launch and Analytics

Part of the [GDD master](00-master.md). Sources: `docs/research/launch-2026-12.md`, `economy-2026-12.md`, `names-2026-12.md`.

## What Roblox ranks (since 15 Jun 2026; window widened from 7 to 28 days)

Main signals: play-through rate, **first-play bounce rate** (under 60 s, and 61–180 s), **play days per user**, and **playtime per user, capped at 60 min a day**. Each is measured for D1, D2–7 and D8–28. Second tier: co-play days, qualified play sessions, spend days, Robux per user. Ads and search add players but do not count in the ranking. A custom thumbnail is required for Home impressions. Near-duplicate titles or descriptions are shown less.

| Signal | Our feature | Telemetry event |
|---|---|---|
| Bounce < 60 s | first cut in under 3 s, first upgrade at 24 s (sim v10), free Epic at 45 s | `ftue_step` 1–4 |
| Bounce 61–180 s | Spore lesson ~0:12, first bank + 50 Gems, second summon before 3:00 | `ftue_step` 5–8 |
| Playtime | zone 1 boss at 17.0 min (sim v10) | `delve_end`, `boss_kill` |
| Play days | 8 h Dojo cap, daily login (day 7 = Legendary), free summon every 4 h, Saturday updates | `session_start` with `days_since_last` |
| Co-play | Mega-Pod, +10% coins per friend in the server (max +30%) | `megapod_join`, `session_start.friends_in_server` |
| Spend days | daily shop (week 2), starter pack | `offer_view`, `offer_buy` |

## Telemetry (`Telemetry.luau`, from M1; Roblox AnalyticsService funnels and custom events)

`AnalyticsService` allows at most 3 custom fields per event and 8,000 field-value combinations per experience (13). So every field below has few possible values, numbers go into the event's `value`, and nothing unique (session id, user id) is ever a field. Creator Analytics already splits results by place version.

| Event | value | Custom fields (≤ 3) |
|---|---|---|
| `ftue_step` | step 1–8 (all custom field values are sent as strings via `tostring`, keys `Enum.AnalyticsCustomFieldKeys.CustomField01–03.Name`, at most 3 per event) | onboarding funnel event (`LogOnboardingFunnelStepEvent`), step names spawn, first_cut, spore_warning, upgrade_affordable, first_bank, first_upgrade, epic_granted, second_summon |
| `api_fail` | 1 | `service` policy / gamepass / datastore |
| `session_start` | 1 | `days_since_last`: 0 / 1 / 2–7 / 8+; `friends_in_server`: 0 / 1 / 2 / 3+ |
| `delve_end` | the run's deepest metre (`runMaxX`) | `reason` bank/out_of_spore/recall/disconnect/auto_force_off, `is_auto`, `zone` = `zoneAt(max(1, ceil(runMaxX)))` |
| `boss_kill` | minutes since first join | `zone`, `rebirths` 0 / 1–2 / 3–5 / 6+ |
| `rebirth` | rebirth count | none |
| `upgrade_buy` | new level | `card` |
| `summon_roll` | 1 | `currency`, `rarity`, `shiny` |
| `receipt` | save ms (0 when no save ran) | `product`, `result` (`error` when the grant throws inside its `pcall`) |
| `offer_view` / `offer_buy` | 1 | `trigger` |
| `dojo_claim` | hours away (capped 8) | none |
| `cut_reject` | 1 (at most once per 10 s per player) | `reason` |
| `megapod_join` | 1 | `completed` yes/no (logged for every player who entered, when the event ends, or on leaving the server mid-event as no) |
| `schema_mismatch_kick`, `profile_lock_fail` | 1 | none |

That is 16 event names (custom fields go into `CustomField01`–`03` in the order listed), inside the limit of 100; frame time comes from Creator Analytics' own performance dashboard, so there is no custom perf event. Allowed field values (asserted by `Telemetry`): `cut_reject.reason` beyond_reach / no_token / spore_zero / boss_rule / kick; `offer_view.trigger` and `offer_buy.trigger` keep_loot / lungs / starter / coins2x / crystals (`crystals` is viewed once per Summon panel open; `offer_buy` is logged when the matching product or pass is bought within 120 s of an `offer_view` of that trigger, which the server keeps per session); `receipt.product` the `Products.luau` product keys; `upgrade_buy.card` blade / lungs / speed; `summon_roll.rarity` 1–5 and `shiny` true / false (fixed grants: FTUE Epic, Starter Pack, login day 7 and the daily featured Epic, send `SummonResult` but log no `summon_roll`); `delve_end.zone` and `boss_kill.zone` 1 to the number of zones; `receipt.result` granted / cached / timeout / error; `summon_roll.currency` gems / crystals / free / shop. `LogCustomEvent` needs a player, so server-wide failures (`liveops_fetch_fail`) are not analytics events: they are `warn()` lines with `game.JobId`, place version and UTC time. For 3 AM debugging, every failure also writes one `warn()` line with session id, `game.JobId`, place version and reason; these lines are meant to appear in the Creator Dashboard error report (**UNVERIFIED** that `warn` lines are included: check in M1). Critical failures (receipt timeout or error, ProfileStore lock failure, 3 LiveOps failures in a row, PolicyService failure) also call `task.spawn(error, msg)`, which the error report does include.
Alert thresholds **[TUNE]**: `api_fail` (policy) above 1% of `session_start`; `NotProcessedYet` above 1% of receipts; ProfileStore lock failures above 0.5% of joins; `cut_reject` above 0.5 events per active player-minute (the event is throttled, so a share of batches cannot be computed); `liveops_fetch_fail` 3 polls in a row.

## Soft launch plan

1. **Thumbnails:** 4 thumbnails through Roblox thumbnail personalization (each is shown to a random group of players and scored on qualified play-through). Two feature a Secret summon; two feature the giant slash.
2. **Ads, used only to measure:** Roblox's Nov 2025 benchmark costs $0.0113 per play for retention campaigns. $110 buys about 10,000 plays at that price; a weak thumbnail can cost $0.03–0.05 a play, so plan two test waves of $150–250 in total. Read D1, the bounce bands, and the `ftue_step` funnel.
3. **Decide:**
   - If D1 is 12% or more **[TARGET]** and bounce under 60 s is below the peer median: open a Discord, run a creator contest of 10,000 R$ **[TUNE]** (APL ran 100,000 R$), and plan the seasonal update (Chop a Tree went from 1,159 to a 114,053 peak after its 30 Nov Christmas update).
   - If D1 is below 12%: fix the first 3 minutes, test again, and spend nothing on growth.
4. **Why not spend more on ads:** DevForum postmortems report 20k–25k R$ of ads ending at 10 concurrent players once the campaign stopped; ads do not fix retention.

## KPIs to beat

| KPI | Target | Benchmark |
|---|---|---|
| D1 retention | ≥ 12% | Roblox dashboard example peer median 12.11%, p90 18.73% |
| 30-day keep after a spike | ≥ 26% | median 2026 breakout (rolearn) |
| Payer conversion (daily) | ≥ 1.3% | platform Q3 2026 |
| Revenue per daily payer | ≥ $0.72 | GameAnalytics 2025 median |
