# Rootbound V1: 2.5D Delve-and-Retreat Incremental for Roblox

*   **Author:** c0mbateRxd
*   **Status:** Draft
*   **Date:** 2026-12-18
*   **Source:** `concepts_brief.md` (A+ Rootbound lean, locked 2026-12-18), `docs/research/market-2026-12.md`, `docs/research/luau-tech-2026-12.md`

--------------------------------------------------------------------------------

## Overview

Rootbound is a Roblox game seen from the side. The player walks right into a wall of living vines, and an always-on swing cuts them into coins and seed pods. The deeper the player goes, the more each cut pays, but a Spore meter drains faster with depth. Vines grow back behind the player, so getting home means cutting a way out. Coins only count once the player reaches the hub. In the hub, coins buy upgrades, and seed pods hatch into Sprouts, small creatures that earn coins in the Grove, including while the player is offline. Each zone ends with a boss, the Heartroot. Every 15 minutes the whole server escorts a giant Mega-Pod back to the hub for a shared reward.

This document covers the full launch version (V1), built in five milestones (M1–M5): two zones, one boss, the Grove, the Mega-Pod event, three game passes and two developer products. Zones 3–5, Rebirth and weather mutations are designed to ship later as Saturday updates. They must be addable by editing configuration tables, without changing game logic.

## The Problem

**For the player.** The GrassChopper demo (Steam, 4 Jun 2026; 97% positive across 650 reviews) showed that "push deeper, run out of air, get out, upgrade" holds players' attention. Its players also named specific failures: the side farm is a chore, jumping does nothing useful, the skill tree has to be panned around and is hard to use, the game stutters when many grass tiles or particles are on screen, zone 2 turns into holding a button down, and the content runs out after about 2.5 hours. The full game has no release date six months after the demo, and there is no mobile version. Roblox players, about 80% of whom play on phones (third-party figure; Statista says 83% sign in on mobile), have no game with this loop.

**For the business.** Cutting alone does not draw a Roblox audience. The existing grass-cutting games peak between 182 and 7,013 concurrent players, and DIG, the 2025 digging hit, now peaks at 724. What earns on Roblox in 2026 is collecting creatures that mutate and keep earning while you are away: Chop a Tree and Grow an Egg (85.5K concurrent, +190% over 7 days), Pet Simulator 99 (65K) and Grow a Garden (Saturday updates and timed events). The problem is to wrap the proven GrassChopper loop inside the proven Roblox collect-and-return loop, on a phone screen. It has to be built and maintained by one developer with free worker agents, and still ship weekly updates.

**What we are not sure of (the counter-argument).** Roblox players expect 3D, and a 2.5D game can read as cheap or odd in the first 5 seconds. The creature-hatching layer, which carries the earnings, is also the most crowded part of Roblox. If the delve is not fun on its own, the Sprouts will not save it. This is why V1 is kept small and measured before more content is built.

## Goals

All numbers below are **targets we set**, not research results. Each one is measured with Roblox Creator Analytics or our own telemetry events.

*   **G1, first minute:** a new player makes their first cut within 3 seconds and buys their first upgrade within 30 seconds, with no text tutorial or modal window. Measured by the `ftue_step` telemetry funnel; target: 70% of new players reach step 6 (first upgrade).
*   **G2, retention:** D1 retention of 12% or more. Roblox's dashboard docs show 12.11% as an example peer median, so 12% means "at least average for similar games". Stretch goal: 15%.
*   **G3, session length:** average session of 19 minutes or more (figure from GAME_BRIEF, unverified).
*   **G4, every GrassChopper flaw fixed:** jumping has three uses (hazards, aerial pods, slam). The Grove runs itself with no planting. Upgrades are one vertical list of cards with Buy and Buy Max buttons. Every fifth upgrade visibly widens the cut. Content runs past 3 hours through Rebirth and Saturday zones.
*   **G5, phone performance:** frame time of 16.6 ms or less (60 FPS) and 300 draw calls or fewer (our cap; Roblox guidance is 500) on a phone-sized test viewport. This holds during a 12-player Mega-Pod event, and no foliage, loot or damage text is created at runtime once the pools are full.
*   **G6, no lost purchases or saves:** a test purchase is still granted after a forced server shutdown, and a player's coins, upgrades and Sprouts survive a rejoin.
*   **G7, Saturday updates are data:** adding a zone, Sprout set, mutation or timed event changes only files in `src/shared/Config/`. A server event can be switched on without publishing a new version.
*   **G8, monetization does not block the game:** everything that can be bought can also be earned or reached by playing. Keep Loot (the revive) is also available free by watching a rewarded video ad, once the game qualifies for ads (2,000+ monthly visitors). Payer rate is measured in the soft launch, not assumed.

## Non-Goals

*   **Player versus player play or stealing creatures.** It is the highest-earning model on Roblox (Steal a Brainrot), but it multiplies the anti-cheat and ownership code, and it reads as a copy.
*   **Trading Sprouts** before a locked two-player swap is designed. A trade done badly duplicates or deletes items.
*   **Shared delve lanes.** Each player cuts their own lane; only the hub and the Mega-Pod event lane are shared.
*   **Zones 3–5, Rebirth and weather mutations in V1.** They are designed now and released as Saturday updates.
*   **Custom 3D models from Blender or other tools.** V1 uses Roblox Parts, Neon and SmoothPlastic materials, Trails, Beams and particles.
*   **Frameworks and extra tools:** no Knit, Flamework, React-Lua or Fusion, no external servers or databases, and no Rokit or StyLua. Selene is still undecided (see Open Questions).
*   **Console-specific menus.** Console players get the default Roblox controls on the same layout.

## Open Questions

*   **Selene in worker checks:** 5 of 7 reviewers asked for it, because `rojo build` does not check Luau code. Without it, broken scripts are only caught in Studio playtests. The author has not decided.
*   **Tuning values are guesses:** vine regrowth time (20 s), the depth multiplier (1 + depth/25), Spore drain per meter, offline cap (8 h), hit-stop (40 ms), boss warning time (0.8 s). Each one needs playtests to settle.
*   **Rewarded video ads:** they need 2,000+ monthly visitors, so Keep Loot can only be paid until the game qualifies. Does the paid-only version at launch feel like a paywall?
*   **Event switching without republishing:** whether to read the event schedule from a DataStore key or from MemoryStore is decided in the Technical Plan.
