# 2.5D Delve-and-Retreat Incremental for Roblox: Three Concepts

* **Author:** c0mbateRxd
* **Date:** 2026-12-18
* **Status:** Round 1 review done (7 Goldfish lenses on agy-medium; raw reviews in `.conductor/wt/misc-gf-*/reviews/round-1/`). Sources: `GAME_BRIEF.md`, `docs/research/market-2026-12.md`, `docs/research/luau-tech-2026-12.md`.

## Overview

The game is a side-scrolling action incremental for Roblox: cut into hostile, regrowing terrain, earn more per item the deeper you go, get back out before your meter runs out, spend what you banked on upgrades, then break the zone's boss. The mechanical reference is the GrassChopper demo. Its full game has still not shipped six months after the demo, and it has no mobile version. The target player is a young Roblox player on a phone. **Targets (our goals, not research findings):** D1 retention of 12% or more (the Roblox dashboard docs show 12.11% as an example peer median, not a platform figure), sessions of 19 minutes or more (from GAME_BRIEF, unverified), and a payer rate measured in the soft launch, not guessed in advance.

**Author's ranking rule (2026-12-18):** pick whatever reaches the widest Roblox audience, keeps players coming back, and earns the most per player. Concepts may be mixed. No other constraints were given.

## Analysis

### 1. What the research changed in GAME_BRIEF.md

| Claim in brief | What we found | Effect on design |
|---|---|---|
| GrassChopper demo: 97% positive, 650+ reviews, June 2026 | Confirmed: demo released 4 Jun 2026, 97% of 650, all-time peak 701 concurrent. The full game is "Coming soon" with no date. The busiest Steam threads are "Is this ever going to be released?" and "Abandonware". | The window is open, but the reference audience is small (701 peak on Steam). We are not borrowing an audience. We borrow only the loop. |
| Players complain about the farm, the jump, skill-tree panning, stutter and ~2.5 h of content | Confirmed in Steam discussions, plus one more: zone 2 is a grind of holding the mouse button. The "sell-all underpays" bug could not be verified. | Add a fix for the zone-2 grind: the cut width must grow visibly every few upgrades. |
| ~68% of sessions on mobile | Statista: 83% of users signed in on mobile (Dec 2025). Third-party trackers put sessions at ~80%. | Design phone-first. PC gets the same layout plus keys. |
| D1 median 10.3%, D7 1.6% | Third-party figures. Roblox's own dashboard example puts the D1 peer median (p50) at 12.11% and p90 at 18.73%. | Target D1 ≥ 12% to beat the peer median, 15% as the stretch goal. |
| No Roblox hit owns this niche | Correct for 2.5D. But the 3D grass games are small: "+1 Cut Grass Adventure" draws ~590 concurrent players (peak month 6.2K), "Cut Grass!" peaked at 7,013, and "Grass Cutting Incremental" had 182 playing. DIG, the 2025 digging hit, now peaks at 724. | **Cutting is not the hook on Roblox.** The top earners sell collecting, mutations and social drama. Cutting has to be the satisfying verb inside a collection game, not the whole pitch. |
| Weekly Saturday updates | Confirmed: Steal An Egg (Sat ~15:00 UTC), Steal a Brainrot (Sat ~20:00 UTC plus admin abuse), Grow a Garden (Sat 21:30 UTC plus a mid-week admin event), 99 Nights (every 2nd Saturday). | Plan a Saturday 20:00 UTC update with a 30-minute server-wide event before it. |
| Monetization math | DevEx pays $0.0038 per earned Robux (balances from 5 Sep 2025 on), and $0.0054 for eligible US 18+ spend. A creator earns 70% of a pass or product sale. Managed Pricing (regional pricing plus price testing) showed a median 4% earnings lift. Rewarded Video ads need 2,000+ monthly visitors. | 399 R$ pass → 279 earned R$ → **$1.06**. Opt into Managed Pricing at launch. Use rewarded video as the free alternative to the paid revive. |

**The strongest 2026 signal:** "Chop a Tree and Grow an Egg" has 85.5K concurrent players, only 36.4M visits and +190% over 7 days (Bloxism), so it is growing now. Chopping that feeds egg hatching is proven *now*. Pet Simulator 99 (65K concurrent) proves "break things, hatch pets, Daycare pays while offline". That is why all three concepts below turn the drops into collectible creatures or items with mutations. A coin pile alone does not hold players.

### 2. Technical findings that shape the build (from web-luau report)

- **Input:** Roblox's new Input Action System was fully released on 11 Jun 2026. The default player scripts switch to it in early 2027, and the old `GetMoveVector()` is removed in mid-2027. The controller will read move input through `InputAction`/`InputContext` from day one, or the game breaks mid-2027.
- **Locking the 2.5D plane:** a `PlaneConstraint` added to the character on `CharacterAdded` is the documented way to remove depth movement. The camera is `Scriptable` and updates every frame through `BindToRenderStep` at `RenderPriority.Camera + 1`.
- **Pooling:** move pooled parts far away by CFrame; don't reparent them. Move groups with `workspace:BulkMoveTo` (it starts paying off above ~30–50 parts). Each `BillboardGui` costs about one draw call, so floating damage numbers use a fixed pool of ~24 labels. The budgets to stay under are 500 draw calls and 500k triangles.
- **Saving and purchases:** ProfileStore 1.0.3 is one module file, copied into the project. The receipt handler keeps a cache of `PurchaseId`s and returns `PurchaseGranted` only once that ID appears in `Profile.LastSavedData`, so a server crash cannot eat a purchase. The DataStore limits (live 2026) are 500 MB + 1 MB per lifetime player, far above our ~5 KB per player.
- **Tooling, decided by the author:** install only Rojo and its Studio plugin. Skip Rokit, StyLua and Selene. Studio MCP is not connected yet. Install the official `roblox-studio-agent-plugin`, then turn on "Enable Studio as MCP server".

### 3. Fixes common to all three concepts (GrassChopper flaws → rule)

| # | Flaw | Rule in every concept |
|---|---|---|
| 1 | Boring farm | The hub runs itself: creatures or machines work without any planting step. Rare **mutations** roll on a timer, and joining shows an "offline earnings" popup. |
| 2 | Jump is pointless | Three jobs for jumping. Ground hazards force you to jump over them. Rare loot hangs above the ground and can only be hit in the air. Pressing down in the air does a **slam** that clears a wide area and is the boss's weak-point attack. |
| 3 | Skill-tree panning | No graph. One vertical list of cards with **Buy** and **Buy Max**, sorted so the next affordable card is on top. |
| 4 | Stutter | Everything pooled. Foliage is built from a fixed set of reusable "column" parts that scroll with the player. Draw-call cap of 300 on mobile (our own safety margin; Roblox staff guidance is 500). |
| 5 | Economy bugs | Server-owned integers only. The cost formulas live in one config module and are covered by a self-test module. The server rejects swings that come too fast or reach too far. |
| 6 | Weak feedback | The loot magnet starts at 8 studs. Hit-stop is 40 ms. Screen shake is off by default for mobile. Boss attacks show a red warning shape 0.8 s ahead. Skill presses are buffered for 150 ms. **Auto-swing is always on.** |
| 7 | 2.5–3 h ceiling | Five zones, then Rebirth (a permanent multiplier), plus a creature/mutation index and Saturday updates. |
| 8 | Zone-2 grind (newly found) | Every 5th upgrade visibly widens the cut and changes the scythe trail. A run should never feel like holding a button. |

---

### Concept A: ROOTBOUND (sprout-hatching jungle delve)

**1. Title, theme, look.** You cut into a living jungle wall that grows back. Inside are **Sprouts**: small creatures trapped in seed pods. The world is bright green-to-violet neon vines (Neon material plus SmoothPlastic) against a dark background, so the contrast reads on a thumbnail. *Thumbnail:* a giant glowing slash through a wall of vines, with a rainbow mutated Sprout popping out. *9:16 clip:* a tall vertical shot of the tunnel closing behind the player as they sprint out with a full bag.

**2. Core loop and twist.** Walk right → auto-swing cuts vines → pods drop seeds and coins → the **Spore meter** (oxygen) drains faster with depth → retreat → bank → hatch → upgrade → break the **Heartroot** boss.
*Twist: the tunnel closes behind you.* Cut vines regrow over 20 s, so the way back is not free: you cut your way out again, and the retreat becomes the tense part instead of a dead walk. Jumping: thorn waves roll along the ground (jump over them), golden pods hang from the ceiling (hit them in the air, 5× value), and the slam breaks "thickets" (big HP blocks).

**3. Retention.**
- *FTUE, second by second:* 0 s, spawn facing a glowing vine wall with a floating "→" arrow and no dialog. 1 s, auto-swing hits; 3 vines burst into coins with a sound. 5 s, the first pod pops and a Sprout seed flies into the bag. 12 s, the bag counter pulses. 20 s, an upgrade card appears above the hub door ("Sharper Blade 10 coins") and a glowing path points back. 28 s, the player walks back and taps **Buy**; the cut width visibly grows. 35 s, the first egg hatches automatically into a Sprout with a roll-reveal animation. 45 s, the Sprout follows the player and auto-cuts. 60 s, the Spore meter appears for the first time at 10 m depth, with the "come back" warning shown in context.
- *Depth risk-reward:* the coin multiplier is 1 + depth/25 (×5 at 100 m). Pod rarity tables shift every 20 m. Dying drops 100% of the unbanked bag, and it stays where you died for 60 s (recoverable), or you buy or watch an ad to keep 100%.
- *AFK loop:* hatched Sprouts sit in a hub **Grove** where each generates coins per second. Every 5 minutes a weather event (Rain ×2 growth, Sun "gold" mutation chance, Storm "shock" mutation) rolls mutations on the Sprouts you own. Offline earnings are capped at 8 h (Bee Swarm caps at 24 h; a shorter cap brings players back 3×/day). Grove capacity is limited, so players keep merging and swapping.
- *Social hook:* every 15 minutes the **Bloom Surge** server event runs: a giant shared Heartroot appears in the hub, everyone hits it in a 90-second co-op window, and everyone gets a guaranteed rare pod. The Grove is visible to other players (walk past it). A depth leaderboard. Sprout trading at a trade booth from M5 (gated behind 1 h of playtime to slow scammers).

**4. UI and button budget.**
| Area | Mobile | PC |
|---|---|---|
| Top (top 40% of screen) | Depth `42m/100m`, Spore bar (green→yellow→red), coins, bag + multiplier `×2.7` | same |
| Left thumb | Roblox thumbstick (left/right only) | A/D |
| Right thumb | Jump (system), **Skill** (cooldown ring), **Recall** (shown only below 30% Spore) | Space, E, R |
| Side icons (4) | Upgrades, Sprouts, Shop, Settings | same; hidden in the delve on mobile, shown in the hub |
| Auto-swing | Always on; a Settings toggle turns on manual (tap to swing) | Click swing is optional |

There are 2 custom combat buttons plus Jump, within the 2–3 limit. The slam is "down + jump in the air" on PC; on mobile it is drag-down on the thumbstick while in the air, with no extra button.

**5. Monetization.** (Earned = 70%; dollars at $0.0038/R$.)
| Item | Type | R$ | Earned R$ → $ | Why it does not feel paywalled |
|---|---|---|---|---|
| 2× Coins | Pass | 349 | 244 → $0.93 | Speed only |
| Deep Lungs (+50% Spore) | Pass | 299 | 209 → $0.79 | You can still reach the same depth by upgrading |
| Super Magnet | Pass | 149 | 104 → $0.40 | Convenience |
| +3 Grove slots | Pass | 249 | 174 → $0.66 | More of what you have |
| VIP (tag, +10% luck, daily pod) | Pass | 449 | 314 → $1.19 | Flex |
| Keep Loot (revive) | Product | 29 | 20 → $0.08 | A rewarded video does the same thing free |
| Server Bloom Storm (15 min, 2× luck for everyone, buyer named in chat) | Product | 149 | 104 → $0.40 | Buying it helps everyone in the server |
| Pod packs (3/10/30) | Product | 79/229/599 | | Top 1–5% of spenders |
| Mutation reroll | Product | 49 | | Optional |

Free side: playtime gifts at 5/15/30/60 min, a login streak, a group-join gift (a Sprout), and a Premium +10% bonus.

**6. Zones and updates.** Z1 Rootwild (0–100 m) → Z2 Thornmarsh (ground thorn waves) → Z3 Sporecave (darkness: Sprout light radius matters) → Z4 Crystalroot (aerial crystals dominate) → Z5 Hollow Heart (the boss rush), then Rebirth (×1.5 coins permanently, resets zones, keeps Sprouts). Each Saturday ships one of: a new Sprout set and mutation, a limited event zone, a new boss phase, or a new weather. All of these are rows in config tables.

---

### Concept B: TIDEBREAKER (reef dive and mutation aquarium)

**1. Title, theme, look.** A coral reef overgrown with hostile glowing coral. You break through it on the sea floor. There is no terrain water: it is faked with blue fog, caustic light Beams and bubble particles. Because the oxygen bar is real air, nobody needs it explained. The neon coral against a deep navy background is the strongest thumbnail contrast of the three. *Clip:* the screen darkens, an angler-light boss lunges, and the player slams it.

**2. Core loop and twist.** Walk and swim on the sea floor with lower gravity → break coral → collect shells and **Fish** in a net → the Air bar drains, faster deeper → surface → fish go into your **Aquarium** → upgrade → break the **Kraken Root**.
*Twist: low-gravity jumps.* Jump height is 3× normal and you drift down slowly, so aerial combat is the main skill: pearls hang in open water and currents push you. Pressure grows with depth and dims the light. Rare fish only appear in the dark.

**3. Retention.**
- *FTUE:* 0 s, spawn on a dock and auto-dive (a splash camera move). 2 s, coral wall; auto-swing breaks it into shells. 6 s, the first fish swims into the net. 15 s, a pearl floats above you with a "JUMP" arrow; the jump hits it for a 5× burst. 25 s, the Air bar flashes for the first time and an arrow points up. 32 s, surface: the fish lands in the aquarium and starts paying 1 coin/s. 40 s, **Buy** "Longer Breath". 60 s, dive again, now visibly deeper.
- *Depth risk-reward:* the multiplier is 1 + depth/20. Rare fish need darkness (below 60 m). Dying loses the net.
- *AFK:* the Aquarium pays per fish, and each **tide** (every 10 min) rolls mutations (Glow, Ghost, Golden). Offline cap 8 h.
- *Social:* a server **Whale Fall** event every 20 min (a giant whale carcass sinks; everyone dives for it). Visiting aquariums. A fish index.

**4. UI.** Same layout as A. The Air bar replaces Spore. Swimming uses the same thumbstick, with Jump held to rise.

**5. Monetization.** Same structure as A: 2× Coins 349, Big Lungs 299, Magnet 149, +Tank slots 249, VIP 449, Air Refill revive 29, Server Golden Tide 149, bait packs.

**6. Zones.** Shallows → Kelp Maze → Trench (dark) → Vent Fields (heat damage) → Abyss. Saturday: new fish sets and new tide mutations.

**Extra risk:** low-gravity side-scrolling with `PlaneConstraint` plus custom gravity has to feel tight on mobile. That is the hardest controller of the three, and it is the part most likely to feel floaty and cheap.

---

### Concept C: OVERGROWTH HEIST (shared delve and steal)

**1. Title, theme, look.** Everyone in the server shares one jungle lane. You rescue **Critters** (original meme-like creatures with silly names and sounds) from deep in the vines and carry them back to your **Base**, where they pay income. Other players can raid your base. *Clip:* someone runs off with your Legendary Critter while chat screams. That drama is what Steal a Brainrot (110K concurrent, 74.8B visits) sells.

**2. Core loop and twist.** Delve and cut → grab a Critter (carried overhead, which slows you) → Air meter → run back → place it in your base → income → upgrade. *Twist:* the bag can be stolen. Other players can hit you during the retreat to drop it, and your base has a lock timer.

**3. Retention.** *FTUE:* similar to A, but the first Critter arrives at 15 s. *Depth:* the rarer the Critter, the deeper it is, and the heavier (slower to carry). *AFK:* base income plus the lock timer (you return to re-lock). *Social:* stealing, revenge, Saturday admin abuse.

**4. UI.** Adds a **Hit/Shove** button (3 custom buttons, at the limit) and a base-lock button in the hub.

**5. Monetization.** Adds Base Lock+ (pass 399), Steal Shield (product 49), and "Server Critter Rain" (199) to the A list.

**6. Zones.** Same five zones. Saturdays ship new Critter sets.

**Extra risk:** PvP stealing needs server authority on carried items, anti-exploit work, base networking and moderation of scamming. That is the most net-new code of the three and the weakest fit for a solo developer. It also copies the *Steal a Brainrot* structure closely, which is a reputational risk (a "clone" label).

---

### 4. Ranking (scores 1–5; the product is out of 125)

| Concept | Solo feasibility | Viral potential | Earning ceiling | Product | Main reason |
|---|---|---|---|---|---|
| **A Rootbound** | 4 | 4 | 4 | **64** | Reuses the proven "chop → hatch → mutate → AFK" structure (Chop a Tree & Grow an Egg, PS99). The tunnel closing behind you gives it a distinct clip. |
| C Overgrowth Heist | 2 | 5 | 5 | 50 | Highest ceiling, but PvP plus stealing is 2–3× the code, and it is easy to call a clone. |
| B Tidebreaker | 3 | 4 | 3 | 36 | Best visuals, but the hardest controller, and fish collections earn less than creature pets. |

**Recommendation: A, ROOTBOUND,** with C's Critter-carrying drama added later as a co-op-only event (no theft from bases) to test whether stealing is worth building.

**Arguments against the recommendation:**
- The main bet is that "cut + hatch + mutate" pulls Grow-a-Garden-scale traffic. The genre data says pure cutting games peak at 600–7K concurrent. The hatch/mutation layer carries the earnings, and that layer is the most crowded part of Roblox. We could end up as "another pet game with an odd camera".
- 2.5D is uncommon on Roblox. That is good for standing out, but player expectations are 3D. The camera must sell the view in the first 5 seconds or players leave.
- The tunnel closing behind you could feel unfair instead of tense. The regrowth time must be tuned in playtests (20 s is a guess).
- A solo developer can't make Saturday updates weekly without a data-only content pipeline. If adding one Sprout needs code, the cadence slips.

## Round 1 Goldfish Review: Findings and Changes

All 7 lenses picked **Concept A**. Two of them (inventive, zoom-out) changed what A should be. These changes are now part of the recommendation.

| # | Finding (lenses) | Severity | Change made |
|---|---|---|---|
| 1 | A free **Recall** cancels the "tunnel closes behind you" twist (comprehension, inventive) | Blocker | Recall now takes a 2.5 s stand-still channel that is cancelled if you are hit, **or** you pay 25% of the unbanked bag to recall at once. Banking happens automatically when you reach the hub (x ≤ 0), with a "+X banked" popup. Regrown "retreat vines" have 25% HP and drop 2× coins, so cutting your way out pays instead of punishing. |
| 2 | V1 is too big for one developer; nothing yet proves a 2.5D game holds Roblox players (zoom-out) | Blocker | **V1 = 2 zones + 1 boss + Grove + 3 passes + 2 products.** Zones 3–5, Rebirth and weather mutations become the **first Saturday updates**. The weekly cadence then ships content we already designed instead of content invented under deadline. |
| 3 | The worker check (`rojo build`) does not check Luau syntax or catch undefined globals (design, details, inventive, structural, zoom-out: 5 of 7) | Major | **Open, author decision needed.** Option: one extra exe, `selene` 0.33.0, used only in worker checks. Without it, broken scripts are found only in Studio playtests. |
| 4 | `PurchaseIdCache` grows forever; the receipt wait has no timeout; there is no save schema or versioning (design, details, readiness) | Blocker | Cap the cache at 50 IDs (oldest dropped first). Wait for `LastSavedData` at most 10 s while `Profile:IsActive()` holds, otherwise return `NotProcessedYet`. A `DataSchema.luau` with `SchemaVersion = 1`, `Reconcile()` on join, and additive-only keys on Saturdays. |
| 5 | Server pooled parts can stream out and break damage labels (design, details, structural) | Major | `Workspace.StreamingEnabled = false` (one 2.5D lane is small). All visual pools (vines, orbs, labels) are created on the client. The server keeps only vine HP numbers per player. |
| 6 | No rule says whether the delve lane is shared; cut requests are unbounded (design) | Blocker | **Each player gets a separate lane**, offset 40 studs in depth from the others; the hub is shared. The client batches cut requests at most 5 times a second (a list of target IDs). Sprout auto-cuts run on a 2 Hz server tick. Servers hold 12 players. |
| 7 | Slam by dragging the thumbstick down misfires on phones (comprehension, design, readiness) | Major | Slam = **press Jump again while in the air**, on every device. No thumbstick gesture. |
| 8 | No telemetry before M5, so a drop-off can't be traced (details) | Blocker | `Telemetry.luau` from M1: `ftue_step` 1–8, `delve_end` (bank/death/recall, depth, bag), `upgrade_buy`, receipt failures. These use Roblox `AnalyticsService` funnels. |
| 9 | Saturday updates need a fixed set of event options or each one turns into a code change (inventive, readiness, structural) | Major | A `ZoneConfig` schema from M1 (`DepthRange`, `DrainPerSec`, `HazardType`, `LightRadius`, `GravityScale`) plus 6 event options (yield ×, luck ×, hazard on/off, mutation weight, light radius, gravity). A schedule key in a DataStore switches events without republishing. |
| 10 | A becomes "another pet game" and loses C's best clip (inventive) | Major | **Mega-Pods:** at 60 m and below, a rare pod spawns that you carry overhead (30% slower) back to the hub. In a server event, a giant Mega-Pod appears in a shared lane and everyone escorts it for a group reward. This keeps C's carry-under-pressure drama without theft. |
| 11 | Numbers stated as facts without a research source (all 7) | Minor | Relabelled above as targets. All tuning values (20 s regrowth, 40 ms hit-stop, depth/25, 8 h cap and others) are **starting values for playtests**, not data. |
| 12 | Trading at M5 risks item duplication (design, readiness, structural) | Major | Trading is cut from M1–M5. It ships later only with a locked two-player swap. |
| 13 | Crowded hub events exceed the mobile draw-call cap (design, inventive) | Major | When the frame takes longer than 16.6 ms or more than 6 players are near, the client hides other players' Sprouts and damage text. Characters don't collide with each other. |

Rejected review suggestion: zoom-out's "skip pooling in M1". The brief lists stutter as a top complaint, and a pool of 60 vine parts with CFrame offsets costs about the same code as no pool. `BulkMoveTo` is added only if profiling shows more than 2 ms per frame.

### Revised recommendation: A+ "Rootbound" (A + Mega-Pod carry, lean V1)

V1 contents: Zone 1 Rootwild + Zone 2 Thornmarsh, the Heartroot boss, auto-swing, jump/aerial pods/slam, retreat through regrowth (vines with 25% HP), Sprout hatching, the Grove (coins per second + 1 mutation roll every 10 min), an 8 h offline cap, the Mega-Pod server event every 15 min, passes (2× Coins 349, Deep Lungs 299, VIP 449), and products (Keep Loot 29 / free with an ad, Server Bloom Storm 149).
Saturday updates 1–6: Zone 3, weather mutations, Zone 4, Rebirth, Zone 5, Super Magnet and Grove-slot passes plus pod packs.

## Goals vs. Non-Goals

* **In-Scope Goals (V1 = A+ lean):** 2 zones in V1 (zones 3–5 by Saturday updates); one 2.5D delve loop with oxygen, a depth multiplier and an unbanked bag; jumping that matters (hazards, aerial loot, slam); auto-swing; 5 zones with bosses; a self-running AFK hub with mutations and offline earnings; a server event every 15 min; 5 game passes plus 4–6 products; ProfileStore saving with receipt safety; pooled foliage, loot and text; all content in config tables; a phone-first HUD within the button budget.
* **Out-of-Scope Non-Goals (V1):** PvP stealing; trading in M1–M5; shared delve lanes; Blender or custom meshes; frameworks (Knit, Flamework, React-Lua, Fusion); external backends; Rokit, StyLua and Selene; console-specific UI beyond Roblox defaults; a live ops tool outside Roblox.

## Alternatives Weighed

- **Pure grass cutting with coin farming (as the brief describes it):** rejected by the author's research: the comparable 3D Roblox grass games peak at 182–7,013 concurrent players. Cutting is the verb, not the hook.
- **Concept B Tidebreaker:** ranked third. The low-gravity side-scroll controller carries the highest feel risk on mobile.
- **Concept C Overgrowth Heist:** ranked second. PvP theft costs too much for a solo first build and reads as a Steal a Brainrot clone; it is kept as a later co-op event test.
- **Old `PlayerModule:GetMoveVector()` controller:** rejected. It is removed in mid-2027 when the Input Action System becomes mandatory.
- **Rokit + StyLua:** rejected by the author: install only what building needs (Rojo). Selene: reopened by 5 of 7 reviewers, see finding 3.
- **Free Recall teleport:** rejected in round 1: it cancels the regrowth twist.
- **Thumbstick-down slam:** rejected in round 1: it misfires on phones; slam is a double jump.
- **5 zones + Rebirth + weather in V1:** rejected in round 1 (zoom-out): they ship as Saturday updates instead.

## Key Decisions & Staging for Next Steps

1. Pick a concept (A recommended), or a mix of them.
2. Tune these by playtest, not by guessing: the regrowth time (20 s), the oxygen drain curve, the multiplier slope (depth/25), and the offline cap (8 h).
3. The conductor setup files to generate after the pick are drafted in `conductor_preview.md`.
4. Before Milestone 1: install Rojo plus its plugin, and connect Studio MCP through the `roblox-studio-agent-plugin`.
