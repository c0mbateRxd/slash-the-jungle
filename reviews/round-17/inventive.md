# Round 17 Review — Inventive Catalyst (Mode: BRAINSTORM)

## 1. TRIZ Contradictions & Inventive Transforms

### 1.1 Restricted-Market Compliance vs. Product Value Definition (Blocker)
* **File / Section:** `docs/gdd/03-heroes-summons.md` (Two currencies), `docs/gdd/05-monetization.md` (Developer products, Restricted markets), `design_draft.md` (CUJ 4, Target File 5).
* **Contradiction:** Legal compliance (`ArePaidRandomItemsRestricted` forbids paid Gems/luck) versus preserving Starter Pack and VIP value without inventing an unbacked economy formula. `03` and `05` (table) grant 500 Gems to restricted Starter Pack buyers, while `05` (prose) forbids Gems/luck and replaces them with undefined "coins" ("only its hero and coins"; VIP "+25% coins").
* **Inventive Resolution Pattern:** **Extraction / Taking Out + Intermediary**. Extract policy-dependent reward resolution out of static `Products.luau` literals into a single shared resolver `Products.resolveGrant(productKey, isRestricted)` backed by `Economy.json`. Set restricted Starter Pack to `kaida_emberfang` + `0` Gems + `600` s of `dojoPerSec` (or `10 × ColumnCoins(max(BestDepth, 10))`) so it is bounded and simulatable.
* **Secondary Operational Trade-offs:** Coin-equivalent grants scale with `BestDepth`, requiring the Shop UI to render the computed coin amount from `resolveGrant` so displayed value matches `Receipts`.
* **Ideal Final Result (IFR):** One `resolveGrant` table drives both UI copy and `Receipts`, eliminating policy leaks and doc/code drift.

### 1.2 Join-Time External API Latency vs. < 60 s Bounce Signal (Major)
* **File / Section:** `docs/gdd/09-tech-architecture.md` (Data → Join), `docs/gdd/10-launch-analytics.md` (What Roblox ranks), `design_draft.md` (Target File 12).
* **Contradiction:** Blocking `InitState` on `StartSessionAsync`, `PolicyService`, and **6 parallel `UserOwnsGamePassAsync` calls** ensures accurate pass perks at frame 0, but stalls spawn/HUD readiness against the < 3 s first-cut and < 60 s bounce targets.
* **Inventive Resolution Pattern:** **Preliminary Action + Segmentation (Asynchrony)**. Send `InitState` immediately after `StartSessionAsync` and `PolicyService` (fail-closed) using the profile's cached `Passes` table. Run the 6 `UserOwnsGamePassAsync` checks asynchronously and push only diffs via `PlayerData.pushState`.
* **Secondary Operational Trade-offs:** A player who bought a pass on the web while offline sees cached pass state for ~0.5–1 s until `State` updates.
* **IFR:** `InitState` unblocks on 1 policy call instead of the slowest of 7 external calls.

### 1.3 Zero-Latency Hub/Lane UI Transitions vs. 10 Hz `State` Throttle (Major)
* **File / Section:** `docs/gdd/06-ux-hud-offers.md` (Screen layout), `docs/gdd/09-tech-architecture.md` (Networking → `State`).
* **Contradiction:** Waiting for 10 Hz `State` to hide hub menus/offer cards when entering the lane leaves buttons clickable for 1–2 m at 8 m/s; reading raw `HumanoidRootPart.Position.X > 0` alone misclassifies hub teleports before arrival.
* **Inventive Resolution Pattern:** **Inversion + Beforehand Cushioning**. Hide lane-unsafe UI immediately when local `X > 0` (unless `teleportGrace` is active), while opening hub panels only on authoritative `State`/bank signals, cushioned by server-side `serverX ≤ 0` checks on hub remotes.
* **Secondary Operational Trade-offs:** `ClientState` must track a brief `teleportGrace` flag cleared on arrival at `x = −5 m`.
* **IFR:** Instantaneous UI lock on lane entry with zero teleport flicker.

---

## 2. Contradictions Between Files (Fix with Exact Numbers)

1. **Launch hero count (8 vs. 11) — Major:** `03-heroes-summons.md` (lines 66, 69, 71), `12-art-style.md` (line 8), and `design_draft.md` (lines 12, 172) state **8** launch heroes, while `03` (lines 73–87), `tools/economy.json` (`"roster": [3, 2, 3, 2, 1]`), and `sim-v10-results.txt` use **11** heroes. **Fix:** Update all "8 heroes" references to **11** (and `16` max non-overflow entries to **22**).
2. **Starter Pack hero (`hayate_tidecutter` vs. `kaida_emberfang`) — Major:** `design_draft.md` (Target File 5, line 172) sets `starter {heroId = "hayate_tidecutter"}`, colliding with Day 7 login (`economy.json` line 303). `05-monetization.md` (line 30) and `11-risks-alternatives.md` (line 172) specify **Kaida Emberfang**. **Fix:** Change `design_draft.md` line 172 to `kaida_emberfang`.
3. **Stale VIP daily Gems and Dojo rate in `04-economy-progression.md` — Major:** `04` (Currencies, lines 20, 22) states VIP gives **500/day**, contradicting `04` (line 66), `05` (line 17), `economy.json` (`"daily_gems": 150`), and `11` (line 173). `04` (Offline Dojo, line 34) states `0.003` (`dojo_rate`), contradicting `economy.json` (`0.0015`), `11` (line 172), and `sim-v10-results.txt`. **Fix:** Change `04` lines 20/22 to **150/day** and line 34 to **0.0015**.
4. **Restricted market rules (`03` & `design_draft.md` vs. `05`) — Blocker:** `03` (line 39), `05` (line 30), and `design_draft.md` (CUJ 4, line 70) give restricted Starter Pack buyers **500 Gems** and keep Lucky Summoner/potions/Server Luck, directly contradicting `05` (line 37), which hides those passes/products and bans Gems/luck from all Robux purchases. **Fix:** Align `03`, `05` line 30, and `design_draft.md` CUJ 4 with `05` line 37.

---

## 3. Open Builder Decisions

1. **Restricted Starter Pack coin amount:** Missing from `economy.json` and `Products.luau`; pick a concrete number/formula before M4.
2. **`OfferRules.canShow` boundary:** `06` (line 91) lists `ctx = {inLane, cardOpen, banksNoAfford, coins2xShown, ownedPasses}`, but `design_draft.md` (line 188) leaves ambiguous whether `banksNoAfford >= 3` and `trigger` validation for `"keep_loot"`/`"starter"`/`"lungs"` live inside `OfferRules` or `Hud`. Specify exact `trigger` enum and check ownership.
3. **Unverified M1 platform details:** `ProfileStore` 1.0.3 `OnSave`/`OnAfterSave` hook names (`09` line 112) and whether `warn()` appears in Creator Dashboard error reports (`10` line 39).
