# Cutting feel research, 2026-12

Goal: find out what makes the cutting in Steam **GrassChopper** (and the top Roblox grass-cutting games of 2025-2026) feel addictive, so that **Slash the Jungle** can close the gap. Owner feedback 2026-12-23: the cutting is "not a bit addictive like the original".

Research rules used here: every claim carries a source URL. Anything without a source is tagged **UNVERIFIED**. Where searches returned only a store blurb, that is said plainly.

## Summary

- Searches found **very little hard data**. No source gave foliage density, swath width, seconds per screen, or upgrade cadence for GrassChopper. Those numbers are UNVERIFIED and must be measured by playing the demo, not copied.
- The only sourced design statements for GrassChopper come from its Steam store copy: swing the scythe, earn coins, spend them on upgrades, cut deeper into the overgrowth, and oxygen limits how deep you go.
- The demo has strong player reception (97% positive across 647 reviews in one snapshot). No critic review or Reddit thread on the cutting feel was found.
- The best-sourced advice on feel comes from game-juice talks and articles: layer feedback per hit (sound, shake, particles, floating text), keep it short, and always offer a way to reduce shake. These are secondary write-ups, not the talks themselves.
- Roblox grass-cutting games with real traction: X2 +1 Cut Grass Adventure (62M visits, 97% rating per Rotrends). The others are mid-size. Visit counts come from third-party trackers with inconsistent snapshot dates.

## 1. GrassChopper: what the sources say

| Claim | Source | Status |
|---|---|---|
| Swing your scythe, earn coins, spend them on upgrades, cut deeper into the overgrowth. "An incremental action game about pushing further than anyone has gone before." | https://store.steampowered.com/app/4533250/GrassChopper/ | Sourced (store copy, developer's words) |
| The demo is a separate free app, "GrassChopper Demo", released 2026-06-04 | https://store.steampowered.com/app/4797010/GrassChopper_Demo/ | Sourced (search snippet) |
| Demo reception: 97% of 647 user reviews positive | https://store.steampowered.com/app/4797010/GrassChopper_Demo/ (search snippet) | Sourced, snapshot-dependent. An earlier snapshot showed 138 reviews. |
| Going deep drains oxygen, so the player chooses when to retreat | https://store.steampowered.com/app/4797010/GrassChopper_Demo/ (search snippet) | Sourced (snippet only, not checked on the live page) |
| Grass gets tougher and denser the deeper you go, and tougher grass pays more coins | Search snippet of the store page | **UNVERIFIED**. One search reported it, another could not confirm it. |
| Demo Update #3: "Key Rebinding, New Save System, Art improvements, New Menus" | https://store.steampowered.com/news/app/4533250/view/697647086599933069 | Sourced (page title in fetched copy) |
| Demo Update #2 was titled "Polish & Balance" | https://store.steampowered.com/news/app/4533250/view/669493881546475313 | Sourced (title only, body not read) |
| Oxygen grass got new art by region in Update #3; a later hotfix reverted the oxygen grass visuals | Search snippet of Update #3 page | Sourced (snippet only) |
| Full game: unreleased; a Dutch-language page listed Q2 2026 as planned | Search snippet of store page (Dutch locale) | Sourced, date now past, status unknown |

Not found anywhere: foliage density on screen, cut width at start and how it grows, seconds to clear a screen early vs mid game, upgrade or unlock frequency in the first two minutes, or per-cut feedback layers. All of these are **UNVERIFIED** and should be measured by playing the demo with a stopwatch.

## 2. Player opinion

- No Reddit or YouTube comment thread about GrassChopper was found in search. What players praise or complain about in those places is **UNVERIFIED** and is still open research.
- Steam reviews of GrassChopper's demo are overwhelmingly positive in the snapshots found. No written comments were read, so praise themes are **UNVERIFIED**.
- A different grass game gives a useful hint about what players argue over. Lawn Mowing Simulator's Steam reviews split hard: one reviewer called it "literally the bare minimum of the satisfying lawn mowing experience", while others praised its calm, relaxing feel. Source: https://pcgamer.com/lawn-mowing-simulator-steam-reviewers-have-strong-opinions-about-lawn-mowing and https://kotaku.com/people-have-strong-feelings-about-lawn-mowing-simulator-1847496613 (search snippets; full articles not read). Takeaway: satisfying cutting is judged by how quickly the swath reads as "I did that", not by realism.

## 3. Roblox grass-cutting games, 2025-2026

| Game | Signal | Source | Status |
|---|---|---|---|
| X2 +1 Cut Grass Adventure | 62M visits, 107.9K favorites, 97% rating; released on Roblox 2026-06-28 | https://www.rotrends.com/game/10410945205/X2-1-Cut-Grass-Adventure | Sourced, third-party tracker |
| Grass Cutting Simulator (Hidden Studio) | Released 2023-11-05, last updated 2026-03-26 | Search snippet of rotrends / Roblox listings | Sourced, tracker |
| Cut all the Grass! (Lawn Lovers) | 6.0M visits; peak 15K concurrent in October 2026 | https://rowatcher.com/games/10766349481/cut-all-the-grass | Sourced, tracker, date looks inconsistent with today; **UNVERIFIED** as a number |
| Grass Incremental | Newer (May 2026), 10K+ active, 6.5M+ visits | Search snippet of a guide | **UNVERIFIED** (guide, no tracker) |

Ranking of these games was not found. The X2 numbers are the strongest popularity signal in the results, but they are still tracker figures.

## 4. Feedback layers per cut (general game-feel guidance)

These are secondary write-ups. The talks themselves were not reached.

- Layer effects on each hit: animation, sound, screen shake, particles, all synced. Source: search snippet from https://www.slashskill.com/game-feel-and-juice-the-complete-guide-to-making-your-game-satisfying/ and https://eastondev.com/blog/en/posts/dev/20260521-game-feedback-feel/
- Keep shake short. Always provide an option to reduce or disable it. Source: same search results (snippet).
- A couple of frames of hitstop adds weight to an impact. Source: same search results (snippet). Exact frame count is **UNVERIFIED** as a universal rule.
- One tip: shake the screen slightly opposite the direction of the shot to make firing feel stronger. Source: Vlambeer-related write-up in search results (secondary). Treat as a suggestion to test.
- The talk "Juice it or Lose it" is by Martin Jonasson and Petri Purho (GDC 2012), not Vlambeer. Its thesis: flash, shake, floating text, sound, and particles can make a dull game feel instantly fun. Source: search snippet of https://gamedeveloper.com/design/squeezing-more-juice-out-of-your-game-design- and https://gamejuice.pages.dev/articles/juice-it-or-lose-it-lessons (the second is a weak secondary site).
- Vlambeer's screen-shake talk "The Art of Screenshake" (Jan Willem Nijman) is cited as INDIGO 2013 in most sources; one secondary source says GDC. Check GDC Vault before citing the venue. Source: search snippets only.
- Counterpoint: a research paper notes that when the whole screen is full of wobbling particles, the player cannot read what the system is doing. Keep feedback readable. Source: https://arxiv.org/pdf/2011.09201 (snippet).

Numbers per cut (how many particles, how strong the shake, how long the number text lasts): **UNVERIFIED** from these sources. Tune by feel in the demo.

## 5. Current Slash the Jungle state (from the task, not sourced)

- Walk +x on a 1-D lane, auto-cutting 1 m vine columns.
- Auto-swing when a living column is within 2 m. swing_base 2.0/s. Cut width comes from Blade level.
- Each column is 3 Parts: tall orange stem (~7 studs), leaf, neon tip. Cut one or a few at a time.
- At level 0 the owner advanced ~3 m in 25 s.

Read against the sources: the gap is most likely in feedback density (one cut reads as one small event) and in how often the player gets a new reason to look up (upgrade, number, unlock). GrassChopper's store copy stresses the push-deeper loop with a limit (oxygen), which Slash the Jungle already has (retreat at Spore/hazard limits) but does not show as a visible clock.

## Recommendations for Slash the Jungle

Visual only (no economy numbers change):

1. On each cut, spawn a short particle burst from the stem base and a debris puff per column. Use `src/client/Pools.luau`, not new Instances.
2. Add a per-cut sound with a small pitch random (±a few %) so repeated cuts do not sound like one loop.
3. Show a floating number per cut or per small batch of cuts, with a short life and a pool. Keep it readable: no more than the top few numbers on screen at once.
4. Make the cut visible as a swath: a brief flash or lean on the stem as it is hit, then the stem drops. The owner's stem-and-leaf-and-tip parts are a good base for a two-frame squash.
5. Add a small screen shake on big cut batches only, not on every swing, and add a Settings toggle to turn it off.
6. Add a 1-2 frame hitstop on each batch of cuts (visual freeze only, server timing unchanged).
7. Make the lane readable as "deeper = denser": tint or add a leaf layer that gets thicker per depth band. (Visual; confirm with the owner that it matches the GDD.)

Pacing and economy (proposals only; numbers go in `Economy.json`, never in code):

8. Make the first two minutes give a reason to look up roughly every 15-20 s: an early upgrade, a number pop, or a small unlock. Currently 3 m in 25 s gives almost nothing to see.
9. Raise early cut width or auto-swing reach so a level-0 player clears a visible patch quickly. Target to be set by playtest, not by this document.
10. Add a visible "oxygen/Spore" clock on the HUD so the push-deeper decision is felt, as GrassChopper does.
11. Make deeper columns pay more per cut and show the gain in the number text, so going deeper looks like a reward.
12. Playtest with a stopwatch on the demo first to fill in the UNVERIFIED numbers above before tuning Economy.json.

## Open questions and next steps

- Measure GrassChopper's demo by hand: time to clear one screen at start, at the first upgrade, and at mid depth. Record the numbers here with the date.
- Read the GrassChopper Demo Update #2 and #3 bodies for balance notes.
- Find Reddit and YouTube comments on the demo. Record praise and complaint themes with URLs.
- Confirm the GDC/INDIGO venue of "The Art of Screenshake" via GDC Vault.

## Sources

- https://store.steampowered.com/app/4533250/GrassChopper/
- https://store.steampowered.com/app/4797010/GrassChopper_Demo/
- https://store.steampowered.com/news/app/4533250/view/697647086599933069
- https://store.steampowered.com/news/app/4533250/view/669493881546475313
- https://pcgamer.com/lawn-mowing-simulator-steam-reviewers-have-strong-opinions-about-lawn-mowing
- https://kotaku.com/people-have-strong-feelings-about-lawn-mowing-simulator-1847496613
- https://www.rotrends.com/game/10410945205/X2-1-Cut-Grass-Adventure
- https://rowatcher.com/games/10766349481/cut-all-the-grass
- https://www.slashskill.com/game-feel-and-juice-the-complete-guide-to-making-your-game-satisfying/
- https://eastondev.com/blog/en/posts/dev/20260521-game-feedback-feel/
- https://gamedeveloper.com/design/squeezing-more-juice-out-of-your-game-design-
- https://gamedeveloper.com/design/vlambeer-co-founder-shares-advice-on-building-better-action-games
- https://gamejuice.pages.dev/articles/juice-it-or-lose-it-lessons
- https://arxiv.org/pdf/2011.09201
