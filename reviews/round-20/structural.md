# Round 20 Review — Structural Goldfish

**Guardrails check (00-master.md "The edge"):** All 8 GrassChopper-edge guardrails hold across `00`–`13`, `economy.json`, `econ_sim.py`, and `design_draft.md`. No rule removes delve risk, breaks depth-to-reward/drain scaling, sells a free Recall or boss skip, sidelines cutting, or turns the game into an open-field/AFK/clicker simulator.

---

### 1. Major — `09-tech-architecture.md` (Networking: `InitState` vs Bootstrap wiring)
- **What is wrong/missing:** Line 92 specifies `InitState` must include `restricted`, `dojoJoin {coins, hours}`, `loginReady`, `notes {version, text}`, `enabledFeatures`, and `offers` (always empty at join). Line 97 states `Bootstrap` builds the session snapshot from `Lane`, `MegaPod`, and `LiveOps` (`Spore, bag, autoDelve, inMegaPod, Mega-Pod state, live events, paidLuckUntil, megaPodLuckUntil, offers`), omitting `Economy` (`dojoJoin`, `loginReady`), `PlayerData.isRestricted` (`restricted`), and `LiveOps` (`notes`, `enabledFeatures`), and contradicting line 92 on `offers` being empty at join.
- **Concrete fix:** Update line 97 to list `Bootstrap` assembling `InitState` from `PlayerData` (`restricted`), `Lane` (`spore`, `bag`, `autoDelve`, `inMegaPod`), `MegaPod.getState()`, `LiveOps` (`events`, `paidLuckUntil`, `megaPodLuckUntil`, `notes`, `enabledFeatures`), and `Economy` (`dojoJoin`, `loginReady`), with `offers = {}`.

### 2. Major — `09-tech-architecture.md` (Data: `LastKeepLootBag` overwrite ambiguity)
- **What is wrong/missing:** Line 108 defines `LastKeepLootBag` as "kept until the next out-of-Spore", which contradicts `11-risks-alternatives.md` line 142 ("an empty run leaves the older bag") and `design_draft.md` line 207 (sets both bags only when `bag > 0`). A builder reading `09` alone would zero `LastKeepLootBag` on an empty out-of-Spore run.
- **Concrete fix:** Change `09-tech-architecture.md` line 108 to: `kept until the next out-of-Spore with bag > 0`.

### 3. Major — `09-tech-architecture.md` (Networking: `Lane` require list omits `Telemetry`)
- **What is wrong/missing:** Line 97 states "`Lane` needs only `PlayerData` and `LiveOps`", but `Lane` logs `delve_end` and `cut_reject` (`10-launch-analytics.md`), so it must require `Telemetry` (load order 1, before `Lane` at 4).
- **Concrete fix:** Update `09` line 97 to "`Lane` needs only `Telemetry`, `PlayerData` and `LiveOps`."

### 4. Major — `09-tech-architecture.md` (Performance: `Assets.HeroRig` missing from asset list)
- **What is wrong/missing:** `12-art-style.md` line 8 requires `ReplicatedStorage.Assets.HeroRig` (with a code-built 7-Part fallback), but `09-tech-architecture.md` line 120 lists only `Assets.Hair.<key>`, `Assets.Pod`, `Assets.MegaPod`, and `Assets.Boss<zone>`.
- **Concrete fix:** Add `Assets.HeroRig` to `09-tech-architecture.md` line 120 alongside the same fallback note.

### 5. Major — `09-tech-architecture.md` (Networking: `ClientEvent` `offer_view` missing hub guard)
- **What is wrong/missing:** Line 83 validates `offer_view` for `coins2x` (without pass) and `crystals` (not restricted), but does not check `serverX <= 0` (unlike `starter`/`lungs`, which must be in `offers` cleared on lane entry). A modified client could fire `offer_view` mid-delve.
- **Concrete fix:** Add `and Lane.getServerX(player) <= 0` to `offer_view` validation for `coins2x` and `crystals` in `09` line 83.

### 6. Minor — `07-audio.md` (Mixing rules: malformed Markdown table)
- **What is wrong/missing:** Lines 14–24 split one table into two and place the `Ducking` data row (`| Ducking | music −10 dB... | ducking guides |`) as a Markdown header row above a `|---|---|---|` separator.
- **Concrete fix:** Remove the blank line and `|---|---|---|` separator between lines 22 and 24 so `Ducking` is a normal row in the Mixing rules table.

### 7. Minor — `04-economy-progression.md` (Currencies table taxonomy)
- **What is wrong/missing:** `## Currencies` (lines 17–26) includes `Free summons` and `Login streak` as rows with blank `Spent on` cells; neither is a currency.
- **Concrete fix:** Move `Free summons` and `Login streak` into a separate `## Daily and timed grants` sub-table or list under `04-economy-progression.md`.

### 8. Minor — Cross-file stale number & typos (`11-risks-alternatives.md`, `06-ux-hud-offers.md`, `09-tech-architecture.md`)
- **What is wrong/missing:**
  - `11-risks-alternatives.md` line 163 says "no Recall hold with a wave under 3 s away"; `06-ux-hud-offers.md` line 111 and `economy.json` (`recall.wave_block_s`) specify `2.5` s.
  - `06-ux-hud-offers.md` line 32 has `and and`; line 91 starts a sentence lowercase (`the Starter Pack`).
  - `09-tech-architecture.md` line 106 does not state that `FirstJoinUtc` uses `workspace:GetServerTimeNow()` (needed for `boss_kill` minutes calculation in `10-launch-analytics.md` line 28).
- **Concrete fix:** Change `3 s` to `2.5 s` in `11` line 163; fix both typos in `06`; note `GetServerTimeNow()` for `FirstJoinUtc` in `09` line 106.
