# Slash the Jungle: Game Design Document (master)

Working title **Slash the Jungle** with a rotating update tag, e.g. `Slash the Jungle [⚔️HEROES]` ([names research](../research/names-2026-12.md)). Internal codename: Rootbound Heroes. Concept locked 2026-12-18: the "A+ Rootbound lean".

## One paragraph

A 2.5D side-view delve game for Roblox. The player walks right through a lane of jungle vines that their blade cuts automatically, pushing deeper while a Spore bar runs out, then walks back to bank the loot before it's lost. Coins buy upgrades; Gems summon anime-archetype heroes who follow the player and multiply their damage. Zone bosses give Blade Tiers, Rebirth resets for a permanent bonus, and an offline Dojo earns while the player is away. Built for phones first: two custom buttons plus Jump.

## Files

| # | File | What it decides |
|---|---|---|
| 01 | [Core loop](01-core-loop.md) | delve → push → retreat → bank; Recall; jumping; zones; squad; Auto-Delve; Mega-Pod |
| 02 | [Combat math](02-combat-math.md) | damage, HP, coins, Spore formulas; big numbers; server checks |
| 03 | [Heroes and summons](03-heroes-summons.md) | rarities, luck, pity, two currencies, Shiny, traits, duplicates, roster |
| 04 | [Economy and progression](04-economy-progression.md) | upgrade costs, currencies, Rebirth, Dojo, simulated pacing, pass effects |
| 05 | [Monetization](05-monetization.md) | passes, products, prices, revenue bands |
| 06 | [UX: HUD, buttons, settings, offers](06-ux-hud-offers.md) | button budget, layout, UI style, settings, offer rules, FTUE |
| 07 | [Audio](07-audio.md) | sound per moment, mixing numbers |
| 08 | [Live ops](08-liveops-events.md) | events, weekly updates, event switching |
| 09 | [Tech architecture](09-tech-architecture.md) | folders, remotes, save data, receipts, performance, input, camera |
| 10 | [Launch and analytics](10-launch-analytics.md) | ranking signals, telemetry, soft launch, KPIs |
| 11 | [Risks and alternatives](11-risks-alternatives.md) | top 10 risks, rejected options |
| 12 | [Art style](12-art-style.md) | look, palette, thumbnails, mobile budget |
| 13 | [Toolchain](13-toolchain.md) | software, accounts, keys, limits, worker models |

Numbers: [`tools/economy.json`](../../tools/economy.json), checked by [`tools/econ_sim.py`](../../tools/econ_sim.py); results in [`docs/research/sim-v10-results.txt`](../research/sim-v10-results.txt). Research: [`docs/research/`](../research/). Mistakes and lessons: [`docs/LESSONS.md`](../LESSONS.md). Build milestones: [`conductor/tracks/`](../../conductor/tracks/).

## Locked decisions (do not reopen without new data)

1. Original archetype heroes only; no copied anime characters ([03](03-heroes-summons.md)).
2. Phones first: Skill + Recall + Jump, no other combat buttons ([06](06-ux-hud-offers.md)).
3. Server owns every number with value; the client only plays effects ([02](02-combat-math.md), [09](09-tech-architecture.md)).
4. Paid random items follow Roblox's 26 May 2026 rules: live odds, shown pity, Gems vs Crystals, restricted markets get no paid randomness ([03](03-heroes-summons.md)).
5. No pop-up offers: offers appear only inside screens that already exist ([06](06-ux-hud-offers.md)).
6. No fake near-miss sounds or fake timers ([07](07-audio.md), [06](06-ux-hud-offers.md)).
7. Every number lives in `economy.json` and is simulated before it ships.
8. Weekly Saturday updates; code for weeks 1–2 is built before launch, later code is specified first and built 2 weeks ahead ([08](08-liveops-events.md)).

## Key numbers (sim v10, median bot, 60 min a day, no purchases)

First upgrade 24 s · zone 1 boss 17.0 min · 1B coins 32.7 min · zone 2 boss 105.5 min · Rebirth 1 119.7 min · Rebirth 5 366.0 min (about day 6–7) · offline income 0.24× active.

## Tags used in every file

- **[TARGET]**: a goal we will measure, not a fact.
- **[TUNE]**: a starting value to be changed after playtests.
- **ASSUMED** / **UNVERIFIED**: no source found; treat with care.
- Everything else is sourced (research files) or simulated (economy.json + econ_sim.py).

## Glossary

| Term | Meaning |
|---|---|
| AV | Anime Vanguards (Roblox tower defense with heroes) |
| APL | Anime Pixel Legends (2D side-view hero game, 1.53M peak players) |
| PS99 / PSX | Pet Simulator 99 / Pet Simulator X |
| GAG | Grow a Garden |
| SAB | Steal a Brainrot |
| DAU / CCU | daily active users / concurrent users (players online at once) |
| D1 | share of new players who come back the next day |
| FTUE | first-time user experience (the first minutes) |
| p10 / median / p90 | 10% of bots were faster than p10; 90% were faster than p90 |
| R$ | Robux |
| DevEx | Developer Exchange: turning earned Robux into dollars |
| Pity | a guaranteed result after N summons without it |
| Rebirth | reset progress for a permanent bonus |
| Spore | the timer bar that drains while delving |
| Dojo | where idle heroes earn coins while the player is offline |
| M1–M5 | the 5 build milestones in `conductor/tracks/` |
| A+ Rootbound lean | the concept chosen on 2026-12-18: concept A (delve and retreat) with the lean V1 scope |
| GrassChopper | the Steam game whose delve-and-retreat loop inspired this one (`GAME_BRIEF.md`) |
| EGM | Elephant-Goldfish Model: one agent that keeps the context (elephant) plus reviewers that start fresh (goldfish) |
| MCP | Model Context Protocol: how Claude talks to Roblox Studio |
| Open Cloud | Roblox's web API, used here to edit the `LiveOps/Schedule` DataStore key without publishing |
| Reconcile | ProfileStore's method that fills keys missing from a saved profile with the template's defaults |
| Goldfish | a reviewer agent started with no memory of the design discussion (EGM method) |
| Blade Tier | the damage step multiplier gained for each zone boss cleared in this life (02) |
| Rootgod | working name of a possible rarity above Secret in a later update (03); not in V1 |
| AFS X | Anime Fighting Simulator X, a Roblox game removed after a copyright claim (cited in 11) |
| Sol's RNG, Blox Fruits, Bee Swarm | top Roblox games whose systems are cited as evidence |
| ALS | Anime Last Stand (Roblox tower defense) |
| Defenders | Anime Defenders (Roblox tower defense) |
| Liftoff | a Roblox game whose DevForum postmortem is cited in 11 |
| rolearn | a third-party Roblox stats site cited in 10 |
| GAME_BRIEF | `GAME_BRIEF.md`, the original brief in the repo root |
| conductor | the build workflow: an orchestrator agent plans, free worker agents build and review |

## Launch scope (decided 2026-12-18)

The game ships in two steps. Everything below is already specified; only the order changes.

- **Soft launch (V0.9):** M1–M4 as specified (lane, combat, bosses, upgrades, Rebirth, summons with traits and Shiny, Dojo, all passes and products, Keep Loot, Starter Pack, codes from the `Events.luau` defaults table). Gate: D1 ≥ 12% and the first-3-minute funnel (10).
- **First Saturday updates after the gate:** the daily shop (week 2, as in 08), Mega-Pod, Auto-Delve, the `LiveOps/Schedule` reader, Blood Bloom and darkness.

None of the deferred features is in the simulator, so the soft launch keeps every sim v10 number and every Robux product.

M5 is built after the gate. Until then `Bootstrap` sends `Events.luau` defaults, `inMegaPod = false` and `autoDelve = "off"` in `InitState`, and `Lane`/`Economy` keep their M5 hooks as no-ops.
