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
| 14 | [Naming](14-naming.md) | naming registers, display strings, zone, boss and Ultimate names |
| 15 | [Optimization](15-optimization.md) | performance rules, budgets, how and when each is measured |
| 16 | [Map, camera, lighting and zone art](16-map-world.md) | ground skirt, parallax backdrop, bounds, hub dressing, 10 m markers, 5 zone palettes/gates, client lighting, camera framing |
| 17 | [Animation and feel](17-animation-feel.md) | swing/blade visual, hit-stop, shake, particles, orbs, damage text, squad anim, M2/M3 split |
| 18 | [Roblox rules and compliance](18-roblox-rules.md) | maturity rating, PolicyService, odds disclosure, offers, RTBF, takedown risks |
| 19 | [Social and viral](19-social.md) | invites, notifications, Party API, Presence, friends bonus, leaderboards, join-friend, clip moments, V1 vs later |

Numbers: [`tools/economy.json`](../../tools/economy.json), checked by [`tools/econ_sim.py`](../../tools/econ_sim.py); results in [`docs/research/sim-v10-results.txt`](../research/sim-v10-results.txt). Research: [`docs/research/`](../research/). Mistakes and lessons: [`docs/LESSONS.md`](../LESSONS.md). Build milestones: [`conductor/tracks/`](../../conductor/tracks/).

## Locked decisions (do not reopen without new data)

1. ~~Original archetype heroes only; no copied anime characters.~~ Revoked by the author 2026-12-23: full-size anime-parody heroes with spinoff names, all names and looks in config ([anime-roster](../designs/anime-roster.md)).
2. Phones first: Skill + Recall + Jump, no other combat buttons ([06](06-ux-hud-offers.md)).
3. Server owns every number with value; the client only plays effects ([02](02-combat-math.md), [09](09-tech-architecture.md)).
4. Paid random items follow Roblox's 26 May 2026 rules: live odds, shown pity, Gems vs Crystals, restricted markets get no paid randomness ([03](03-heroes-summons.md)).
5. No pop-up offers: offers appear only inside screens that already exist ([06](06-ux-hud-offers.md)).
6. No fake near-miss sounds or fake timers ([07](07-audio.md), [06](06-ux-hud-offers.md)).
7. Every number lives in `economy.json` and is simulated before it ships.
8. Weekly Saturday updates; zone 3 numbers are simulated before launch and ship in week 1; all M5 code (darkness, Blood Bloom, daily shop) is built only after the D1 gate, later code is specified first and built 2 weeks ahead ([08](08-liveops-events.md)).
9. **The GrassChopper edge stays** (below): every change is checked against the 8 guardrails before it ships.

## The edge: what we keep from GrassChopper (decided 2026-12-18)

Roblox already has grass games: +1 Cut Grass Adventure (82.4M visits), Cut Grass! (32.7M) and Grass Cutting Incremental (30.4M), all 3D fields where you mow, unlock areas and grow stats with no risk ([market research](../research/market-2026-12.md)). None of them is a side-view delve with a breath meter. GrassChopper (Steam, 2-person indie) hooked players with a tense push-and-retreat loop, and that loop is our edge. The 8 guardrails below protect it; a reviewer or builder who finds a change that breaks one must flag it as a Blocker.

| # | Guardrail (GrassChopper feel) | Where it lives | Test |
|---|---|---|---|
| 1 | **Every delve risks the bag.** Running out of Spore loses 100% of the unbanked bag. Keep Loot (29 R$) is the only way back, and no pass, Gem item or upgrade removes the loss (before the first bank it is free, in the FTUE only). | 01, 05 | a passes-owning bot still loses its bag at Spore 0 |
| 2 | **Deeper pays more and drains faster.** `ColumnCoins` and Spore drain both grow with depth, so the deepest metre is the best and the riskiest; the HUD shows depth and the bag at all times. | 02, 06 | coins per column and drain per second rise every metre in `Formulas` self-tests |
| 3 | **"One more metre" is a real choice.** The walk back is never free: above 30% Spore the only way home with the full bag is to walk; Recall works only below 30% and costs 25% of the bag. No instant teleport home is sold. | 01, 05 | no product grants a free Recall |
| 4 | **Cutting is the main verb and must feel good.** Dense columns, hit-stop, chunk particles, combo pitch, a coin pop on each kill, and every upgrade visibly changes the cut (width, blade glow, damage numbers). | 02, 07, 12 | the first upgrade at 24 s is visible on screen |
| 5 | **The jungle fights back.** Columns regrow, thorn waves force jumps, hanging thorns punish careless jumps, pods reward good ones. | 02 | hazards are on from 40 m |
| 6 | **A root boss guards every zone.** A zone opens only by killing its boss with the weak-point Slam; no coins, Gems or Robux skip a boss. | 02, 04 | no product or upgrade sets `ZoneCleared` |
| 7 | **Risk-free income stays a side dish.** Offline Dojo is about 0.24× active income and never more than half of what was banked; Auto-Delve pays 50% coins, no Gems, turns off after 2 hazard hits, and ships after the soft launch. | 01, 04 | sim: offline ÷ active median ≤ 0.25 at 60 min a day, ≤ 0.5 at 10 and 20 min |
| 8 | **Short, tense loops.** A delve lasts 25 s at the start and about 1–3 min later; the first vine starts at the hub edge (x = 0). | 01, 04 | first bank inside the first minute |

What we add that GrassChopper lacks: phones and consoles on day one, jumping with a purpose, no skill-tree panning, Robux-free fairness on every gate, heroes and Rebirth for weeks of play, and weekly updates. What we never add: an open mowing field, coin-bought area gates, egg-hatching pets as the main progression (heroes boost the cut; they never cut for the player), AFK zones, or tap-to-collect clickers.

## Key numbers (sim v10, median bot, 60 min a day, no purchases)

First upgrade 24 s · zone 1 boss 17.0 min · 1B coins 32.7 min · zone 2 boss 105.5 min · Rebirth 1 119.7 min · Rebirth 5 366.0 min (about day 6–7) · offline income 0.24× active (0.5×, the cap, at 10–20 min a day). The bot never loses a bag, so these are perfect-play times.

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
