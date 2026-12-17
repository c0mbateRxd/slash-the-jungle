\# GAME\_BRIEF.md — Roblox 2.5D Overgrowth Incremental (Original Re-Spin)



\## 1. Project Mission \& IP Guardrails

\- \*\*Goal:\*\* Build a super-addictive, mobile-first, high-earning \*\*2.5D side-scrolling delve-and-retreat incremental action game\*\* on Roblox inspired by the core loop of \*GrassChopper\*, re-spun with a 100% original Roblox-native theme, mechanics, progression, and social/monetization layer.

\- \*\*Strict IP Rule:\*\* DO NOT copy \*GrassChopper\*'s title, pixel art style, village narrative, NPC dialogue, upgrade names, or sound assets. Borrow only the proven mechanical genre (\*push deeper into hostile regrowing terrain → manage oxygen/risk → extract → upgrade → break zone root boss\*) and reinvent the theme, visuals, and meta-systems for Roblox.

\- \*\*Primary Business Objective:\*\* Optimize for Roblox's 2026 discovery algorithm—strong \*\*First-Time User Experience (FTUE)\*\*, high \*\*Day 1 / Day 7 retention\*\*, \*\*19+ minute average sessions\*\*, background/co-op CCU stickiness, and lean, high-converting Robux monetization.



\---



\## 2. Reference Analysis: \*GrassChopper\* (Why It Hooked Players \& Every Flaw We Must Fix)



\### Core Concept \& Why It Works

\- \*GrassChopper\* (2-person indie Steam demo, released June 2026; \*\*97% Overwhelmingly Positive across 650+ reviews\*\*) started as a side mechanic inside another game that was so satisfying to play the devs pivoted the entire game around it.

\- \*\*Core Loop:\*\* Side-scrolling 2D action incremental. Swing a scythe to cut dense, regrowing grass; collect coins/drops; push deeper into tougher, higher-paying terrain; manage a draining \*\*Oxygen bar\*\* that forces a tense risk-reward retreat back to safety; invest gold into a branching skill tree and special charge-based attacks (e.g., Boomerang); destroy the \*\*Grass Root Boss\*\* at the heart of each zone to unlock the next tier.

\- \*\*Meta Loop:\*\* Collect dropped seeds and plant them in a hub farm for supplemental passive gold.

\- \*\*Massive Untapped Platform Gap:\*\* Steam/Reddit players repeatedly begged for \*\*iOS, Android, and console ports\*\*, which the devs are not shipping initially. Roblox gives us instant cross-platform mobile, tablet, PC, and console distribution—and no existing Roblox hit owns this specific 2.5D hostile-overgrowth delve niche yet.



\### Verified Flaws \& Player Complaints (MANDATORY FIXES IN OUR DESIGN)

Every known pain point from \*GrassChopper\*'s Steam reviews, discussions, and hotfix logs must be solved at the architecture level:

1\. \*\*Boring Passive Farm Loop:\*\* Players called the farm "quite boring" and tedious to manage/plant.

&#x20;  - \*Our Fix:\* Turn passive income into something visually exciting, automated, and Roblox-social (e.g., auto-harvesting plots/helpers, mutation/rarity procs, offline growth popups on join).

2\. \*\*Useless Jump Mechanic:\*\* Players praised jump/airborne attack animations but noted there was no real gameplay reason to jump other than style.

&#x20;  - \*Our Fix:\* Give jumping and aerial slashes real purpose—leaping over ground thorn waves, dodging sweeping root-boss attacks, smashing hanging rare spore pods/aerial crystals, or slam-attacking dense thickets.

3\. \*\*Skill Tree \& Menu Navigation Friction:\*\* Players literally got stuck unable to pan/scroll the skill tree properly, struggled with slow farm popups, and hit controller/keybind prompt mix-ups.

&#x20;  - \*Our Fix:\* Clean, thumb-friendly vertical/tabbed upgrade cards (no finicky pan-and-zoom web graphs on phones) with instant "Buy" and "Buy Max" buttons.

4\. \*\*Performance Degradation, Stuttering \& Particle Lag:\*\* Players on high-end PCs (4.7 GHz CPU / 32 GB RAM) reported screen tearing and stuttering when selling items or cutting dense grass, forcing the devs into a major grass/particle performance overhaul.

&#x20;  - \*Our Fix:\* Strict \*\*Object Pooling\*\* for all foliage tiles, loot orbs, particles, and floating damage text—never `Instance.new` / `Destroy` spam. Keep mobile locked near 60 FPS.

5\. \*\*Economy \& Calculation Bugs:\*\* Players reported "Sell All" underpaying compared to inventory value, exact-currency purchases failing due to floating-point rounding, and attack-rate exploits.

&#x20;  - \*Our Fix:\* 100% server-authoritative integer/BigNum currency math, automated unit tests on sell/upgrade formulas, and server-side swing cooldown validation.

6\. \*\*Weak Feedback \& Input Frustration:\*\* Early complaints covered weak loot magnetism, excessive camera shake, missing boss/special-grass visual telegraphs, and special abilities failing to fire on rapid clicks or partial charge.

&#x20;  - \*Our Fix:\* Generous default loot magnet that scales fast, toggleable/subtle screen shake + crisp hit-stop, unmistakable glowing boss attack telegraphs, input buffering on special skills, and an \*\*Auto-Swing toggle\*\* on Day 1.

7\. \*\*Short Content Ceiling (\~2.5–3 Hours):\*\* Players completed 100% of the demo in 2.5–3 hours and immediately wanted more.

&#x20;  - \*Our Fix:\* Design for \*\*multi-week retention\*\* with layered progression: multiple biomes, Rebirth/Ascension multipliers, rare collectible Charms/Tools/Mutations, Co-op Boss Raids, and data-driven configs built for weekly Saturday updates.



\---



\## 3. Top-Earning Roblox Game Playbook (2025–2026 Market Reality)



\### A. Art Style That Converts \& Prints Clips

\- \*\*Visual Style:\*\* Bright, stylized, chunky low-poly / clean Roblox Parts (`SmoothPlastic`, `Neon` accents, subtle studs or stylized textures) with \*\*high foreground-to-background contrast\*\*. Avoid muddy hyper-realism—it kills mobile FPS and blurs on thumbnails.

\- \*\*9:16 Viral Clip Design:\*\* Top Roblox breakouts (like \*Grow a Garden\*, \*Steal An Egg\*, and \*Ride A Pet\*) look instantly readable in a 3-second TikTok or YouTube Short. Make every zone look visually distinct (color shift, taller/weirder overgrowth, glowing rare nodes, massive screen-filling slashes, juicy floating numbers, and dramatic boss breaks).

\- \*\*Juice Over Polycount:\*\* Prioritize `Trail`, `Beam`, `ParticleEmitter`, `Highlight` outlines, squash-and-stretch `TweenService` hit reactions, hit-stop frames, and punchy layered SFX over complex meshes.



\### B. UI Simplicity \& Mobile Button Budget

\- \*\*Device Reality:\*\* \~68% of Roblox sessions happen on mobile (44% play both mobile \& PC; 11.5% mobile-only; 40.8% PC-only). Usable screen area drops from 95% on desktop to \*\*55–65% on phones\*\* after safe-area insets.

\- \*\*Strict On-Screen Button Budget:\*\*

&#x20; - \*\*Active Delve Controls (Right Thumb Zone): MAX 2–3 buttons\*\* — (1) `Auto-Swing` toggle (on by default or 1-tap), (2) `Special Skill / Dash` (with clear circular cooldown fill), (3) `Emergency Recall` (appears or pulses when Oxygen drops below 30%). Standard Roblox thumbstick + Jump on left/bottom-right.

&#x20; - \*\*Persistent HUD (Anchored to Top 40% to clear thumbsticks):\*\* Depth meter (`42m / 100m`), Oxygen bar (color-shifts Green → Yellow → Red with warning pulse), Currency + Unbanked Bag indicator (shows active Depth Multiplier).

&#x20; - \*\*Side/Top Utility Icons: MAX 4–5 clean rounded buttons\*\* — `Upgrades`, `Gear/Charms`, `Shop`, `Index/Quests`, `Settings`. Hide non-essential panels while deep in a run or let them toggle cleanly.

\- \*\*UI Engineering Standards:\*\*

&#x20; - Minimum \*\*44×44 px\*\* touch targets; minimum \*\*16 px\*\* font size; \*\*4.5:1\*\* text contrast.

&#x20; - Use \*\*2–4 `ScreenGui`s\*\* with clear `DisplayOrder` layering (`1–5` HUD, `10+` Modals/Shop) and toggle `.Enabled` off when closed.

&#x20; - Style with `UICorner` (8–12px), `UIStroke` (1–2px), and smooth `TweenService` pops.



\### C. Retention \& Discovery Benchmarks (What Makes a Game Ready to Earn)

\- \*\*Win the First 60–120 Seconds:\*\* Casual players bounce in under 2 minutes; core players average \*\*37 minutes\*\*. Zero modal tutorial walls! Spawn player directly facing glowing starter foliage with a diegetic arrow (`"HOLD / TAP TO CHOP"`), trigger a juicy coin shower within 5 seconds, and give them their first noticeable upgrade within 30 seconds.

\- \*\*Target Metrics (2026 Benchmarks across 1M+ MAU titles):\*\*

&#x20; - Beat median \*\*D1 Retention (10.3%)\*\* → aim for \*\*13%–16%+\*\* (p75–p90).

&#x20; - Beat median \*\*D7 (1.6%)\*\* and \*\*D30 (0.5%)\*\* → push toward \*\*3–5%+\*\* via staggered timers, offline progress popups, and weekly updates.

&#x20; - Push average session time past \*\*19+ minutes\*\* (the inflection point where Roblox retention and whale spend spike).

\- \*\*The 4 Pillars of High-CCU Roblox Loops:\*\*

&#x20; 1. \*\*Short Core Loop (2–5 min):\*\* Delve → fill bag / push depth multiplier → retreat → upgrade → visibly smash further.

&#x20; 2. \*\*Background / AFK Hook (\*Grow a Garden\* lesson):\*\* Passive hub plots, automated harvesters, or timed weather/mutation events so players stay logged in and return multiple times a day (median player opens Roblox 3x/day; core users up to 8x/day).

&#x20; 3. \*\*Social \& Viral Trigger:\*\* Shared server events (e.g., server-wide Overgrowth Surge or Co-op Mega-Root Boss every 15–20 min), live depth leaderboards, visible player titles/scythe auras in the hub, and rare collectible/tradable items or charms that encourage bringing friends.

&#x20; 4. \*\*Weekly LiveOps Cadence:\*\* Architecture must make adding a new Zone, Boss, Scythe, Charm, or Limited Event pure data-table additions so Saturday updates stay fast.



\### D. Monetization Design (Lean, Restrained \& High-ARPPU)

\- \*\*Spending Distribution:\*\* Median payers spend under $1, while the \*\*top 5% spend $20+/day\*\* and the \*\*top 1% spend \~$86+\*\*. Under Roblox's discovery algorithm, strong retention paired with thoughtful monetization earns broader algorithmic reach.

\- \*\*Restrained Store Philosophy:\*\* Do NOT gate core fun behind paywalls (top earners like \*Steal An Egg\* and \*Grow a Garden\* stay lean and avoid destroying player goodwill). Monetize \*\*speed, convenience, capacity, luck, and social flexing\*\*:

&#x20; - \*\*Game Passes (Permanent, High Conversion — 4 to 6 core passes):\*\*

&#x20;   - `2x Coins / Yield` (\~299–399 R$)

&#x20;   - `2x Oxygen / Deep Diver` or `2x Swing/Growth Speed` (\~299–449 R$)

&#x20;   - `Super Magnet + Auto-Collect` (\~149–249 R$)

&#x20;   - `VIP` (golden tag, +25% luck, extra passive plot, daily chest) (\~399–499 R$)

&#x20;   - `Extra Charm / Equip Slot` (\~199–299 R$)

&#x20; - \*\*Developer Products (Repeatable Consumables — Whale \& Impulse Drivers):\*\*

&#x20;   - `Emergency Revive / Keep Loot` (cheap 25–49 R$ prompt when dying deep with a huge unbanked haul)

&#x20;   - `Server-Wide 2x Luck / 2x Gold Storm (15 min)` (99–199 R$ — triggers server chat announcement with buyer's name for social flex!)

&#x20;   - `Instant Boss Key / Event Crate / Reroll Tokens` (scaled packs for top 1–5% spenders)

&#x20; - \*\*Free-to-Play Hooks:\*\* Staggered Playtime Reward gifts (5m / 15m / 30m / 60m), Daily Login Streak, Group-Join free bonus (Auto-Swing or Starter Charm), and Roblox Premium +10% passive bonus.



\---



\## 4. Tool Stack — What to Install vs. What NOT to Install



\### REQUIRED (Install \& Use These)

1\. \*\*Roblox Studio\*\* with \*\*Built-in MCP Server enabled\*\* (`Assistant` → `...` → `Manage MCP Servers` → `Enable Studio as MCP server` → `Quick connect` → `Claude Code`).

&#x20;  - Use Studio MCP for: `search\_game\_tree`, inspecting instances/properties, running `subagent` (`explore` and `playtest`), `character\_navigation`, `generate\_mesh` / `generate\_animation` (only sparingly for hero props/emotes), `http\_get` (fetching official Roblox Creator Docs \& Engine API), and reading Output logs.

2\. \*\*Claude Code CLI\*\* (with `claude-conductor` skill active).

3\. \*\*Rokit\*\* (modern Roblox toolchain manager) managing:

&#x20;  - \*\*Rojo\*\* (two-way project sync from `src/` `.luau` files into Roblox Studio) + Rojo Studio plugin.

&#x20;  - \*\*StyLua\*\* (Luau formatter).

&#x20;  - \*\*Selene\*\* (Luau linter to catch globals/bugs before playtesting).

4\. \*\*Git\*\* (mandatory—commit per verified milestone/phase for safe rollbacks).

5\. \*\*VS Code\*\* + \*\*Luau Language Server\*\* extension (for type checking and clean local inspection).

6\. \*\*ProfileStore\*\* (modern, battle-tested session-locked `DataStoreService` module in `src/server/Vendor/` or via `pesde`) so player saves never duplicate or corrupt.



\### DO NOT INSTALL (Explicitly Avoid These)

\- \*\*NO Blender (for V1/MVP):\*\* Unnecessary friction. Stylized Roblox Parts, `Trail`, `Beam`, `ParticleEmitter`, and Studio's Animation Editor / `generate\_mesh` cover everything needed to validate retention and earnings first.

\- \*\*NO Heavy Third-Party Roblox Frameworks (NO Knit, NO Flamework, NO Roact/React-Lua, NO Fusion):\*\* Keep the codebase \*\*clean, strict vanilla Luau modules\*\* (`Server`, `Client`, `Shared/Config`, `Shared/Remotes`). Frameworks add boilerplate that slows AI refactoring and causes version hallucinations.

\- \*\*NO External Databases / Web Backends:\*\* Use Roblox `DataStoreService` (via ProfileStore) + `MemoryStoreService` / `OrderedDataStore` for leaderboards.

\- \*\*NO External 3D Asset Pipelines (NO Meshy/Substance/Maya) in V1:\*\* Ship fun gameplay and juicy feedback first.

\- \*\*NO `Instance.new` / `Destroy` Foliage Loops:\*\* Strictly forbidden for cuttable terrain, loot orbs, or floating combat text—always build lightweight Object Pools.



\---



\## 5. Non-Negotiable Architecture \& Sync Rules

1\. \*\*Rojo vs. MCP Boundary:\*\* Edit `.luau` scripts \*\*ONLY\*\* in local `src/` files synced by Rojo. \*\*NEVER\*\* edit synced scripts directly inside Roblox Studio via MCP (Rojo will overwrite them). Use Studio MCP strictly for inspecting the DataModel, manipulating workspace visuals/lighting, running automated playtests, reading console errors, and checking official Roblox docs via `http\_get`.

2\. \*\*Client-Predicted Feel, Server-Validated Truth:\*\* Play slash animation, hit-stop, particles, and chop SFX immediately on the client; send `RequestCut` to the server, which validates position, reach, and swing cooldown before mutating tile HP and awarding currency.

3\. \*\*Data-Driven Everything:\*\* All zones, depth bands, foliage types, oxygen drain formulas, upgrade cost curves, charms/weapons, bosses, and monetization IDs MUST live in `src/shared/Config/\*.luau`—zero magic numbers in logic scripts.

4\. \*\*Verified Vertical Slices:\*\* Never write 20 untested files at once. Build one phase at a time, run Selene/StyLua, launch a Studio MCP playtest, verify zero Output errors, and commit.

