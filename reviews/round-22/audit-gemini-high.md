# Pre-Build Consistency Audit — Slash the Jungle V1

Audited `docs/LESSONS.md`, `docs/gdd/00-master.md`–`15-optimization.md`, `docs/designs/slash-the-jungle-v1.md`, `conductor/*.md`, `conductor/tracks/m1.md`–`m5.md`, `tools/economy.json`, `CLAUDE.md`, `selene.toml`, `docs/process/skills.md`, and `docs/research/build-refs/*.md`.

## Findings

### 1. [Blocker] M4 Done-when puts Zone 3 and hero rows into `Economy.json`, breaking V0.9, `SelfTest`, and `Lane`
- **Where:** `conductor/tracks/m4.md:5` (`"zone 3 rows and 2 hero rows are in Economy.json; a 3-zone sim run (zone 3 drain_mult and tier_mult) is pasted into the commit"`); `docs/gdd/09-tech-architecture.md:22` (`"Heroes.luau hero rows {id, name, rarity, template, palette, hair}"`); `docs/designs/slash-the-jungle-v1.md:235` (`"Economy.json zone indices 1..#zones all exist in Zones.luau ... Heroes.luau rarity counts match Economy.json roster"`); `docs/gdd/02-combat-math.md:60` (`"when ZoneCleared ≥ #zones there is no boss wall"`); `docs/gdd/00-master.md:113, 116` (`"Soft launch (V0.9): M1–M4 ... keeps every sim v10 number"`).
- **Why it breaks the build:** Hero rows live in `Heroes.luau`, not `Economy.json` (`roster` holds counts only). Adding Zone 3 to `Economy.json` `zones` in M4 changes `#zones` from 2 to 3 before V0.9 ships: `SelfTest` fails unless `Zones.luau` adds Zone 3; `Lane` gates V0.9 players at a Zone 3 boss wall at 300 m (before Zone 3 art/darkness ship in M5/Week 1) instead of continuing under zone 2 rules; and changing `roster` fails `SelfTest` unless `Heroes.luau` adds 2 heroes, altering V0.9 Dojo/summon pacing.
- **Fix:** Update `conductor/tracks/m4.md:5` so M4 runs the 3-zone + 2-hero sim via temporary CLI overrides and pastes the output into the commit, keeping `Economy.json` at 2 `zones` and `[3, 2, 3, 2, 1]` `roster` until the Saturday week-1 commit.

### 2. [Blocker] M1 `Bootstrap` and `SelfTest` require/test M2–M4 modules with no M1 stubs
- **Where:** `docs/designs/slash-the-jungle-v1.md:235` (`"Bootstrap.server.luau ... [M1] ... requires modules in order (Remotes, Telemetry, PlayerData, LiveOps, Lane, Combat, MegaPod, Summon, Economy, Receipts)"`; `"SelfTest ... [M1] ... passes has the same keys as Products.luau ... Heroes.luau ids ... calls the selfTest() of Formulas, SummonOdds, Format, OfferRules and DataSchema"`); `docs/designs/slash-the-jungle-v1.md:249-250` (`"Bootstrap.client.luau (Create) [M1] ... requires client modules"`); `docs/designs/slash-the-jungle-v1.md:170, 178, 186, 209, 213, 217, 221` (`Combat` `[M2–M3]`, `Economy` `[M2–M4]`, `Summon`/`SummonOdds` `[M3]`, `Receipts`/`OfferRules` `[M4]`, `Heroes`/`Products` `[M1–M4]`); `docs/gdd/09-tech-architecture.md:134` (stubs only `LiveOps` and `MegaPod`); `conductor/tracks/m1.md:3`.
- **Why it breaks the build:** Requiring unbuilt M2–M4 modules in M1 crashes startup and `SelfTest` (`docs/LESSONS.md:47`).
- **Fix:** Update `docs/designs/slash-the-jungle-v1.md:235, 249` (and `09-tech-architecture.md:134`) so M1 `Bootstrap` and `SelfTest` require/test only current-milestone modules, or define minimal M1 stubs for `Combat`, `Summon`, `Economy`, and `Receipts`.

### 3. [Blocker] `Enum.PreferredTextSize` uses `"Normal"` instead of `"Medium"`
- **Where:** `tools/economy.json:455-460` (`'"text_scale": { "Normal": 1, "Large": 1.15, "Larger": 1.3, "Largest": 1.5 }'`); `docs/gdd/06-ux-hud-offers.md:74` (`"GuiService.PreferredTextSize (... Normal 1, Large 1.15, Larger 1.3, Largest 1.5)"`); `docs/research/build-refs/input.md:76` (`"Enum.PreferredTextSize: Medium = 1 (default)"`, verified on `create.roblox.com`).
- **Why it breaks the build:** `Enum.PreferredTextSize.Normal` does not exist; default is `Medium`. Indexing `Economy.text_scale[GuiService.PreferredTextSize.Name]` returns `nil` for default players and crashes `Theme.luau` at join.
- **Fix:** Rename `"Normal"` to `"Medium"` in `tools/economy.json:456` and `docs/gdd/06-ux-hud-offers.md:74`.

### 4. [Major] `UserGameSettings.SavedQualityLevel` compared as a number (`≤ 3`) instead of `Enum.SavedQualitySetting`
- **Where:** `docs/gdd/06-ux-hud-offers.md:67` (`'"auto" = on if UserGameSettings.SavedQualityLevel ≤ 3 [TUNE]; or on/off'`).
- **Why it breaks the build:** Verified on `create.roblox.com`: `SavedQualityLevel` is `Enum.SavedQualitySetting` (`Automatic = 0`, `QualityLevel1 = 1` … `QualityLevel10 = 10`). `EnumItem <= 3` errors in Luau, and `.Value <= 3` evaluates `Automatic` (`0 <= 3`) as `true`, forcing Low Graphics Mode on for default Automatic users.
- **Fix:** Update `docs/gdd/06-ux-hud-offers.md:67` to: `q ~= Enum.SavedQualitySetting.Automatic and q.Value <= 3` (`q = UserSettings():GetService("UserGameSettings").SavedQualityLevel`).

### 5. [Major] Unapplied rig fix in GDD 12 (`Motor6D + Animator` vs `"no Motor6D"` + CFrame posing)
- **Where:** `docs/gdd/12-art-style.md:8` (`"Rig: minimal R6-style skeleton with Motor6D joints and an AnimationController + Animator ... (HumanoidRootPart, Torso, Head, 4 limbs; no Motor6D, no Humanoid; Assets.HeroRig, or a code-built 7-Part rig if it is missing): Fx poses them by CFrame and places them on the ground."`); `docs/gdd/11-risks-alternatives.md:238` (`"Also adopted: Motor6D rig with 3 clips"`); `docs/gdd/15-optimization.md:38` (`"AnimationController + Animator"`); `docs/research/build-refs/art.md:5` (flags conflict).
- **Why it breaks the build:** `12-art-style.md:8` contradicts itself in one sentence, leaving M3 builders conflicting specs for `Assets.HeroRig` and `Fx.luau`.
- **Fix:** In `docs/gdd/12-art-style.md:8`, replace `no Motor6D, no Humanoid` with `Motor6D joints, no Humanoid`, delete `: Fx poses them by CFrame and places them on the ground`, and remove the conflict note in `docs/research/build-refs/art.md:5`.

### 6. [Major] `conductor/tracks/m4.md` requires all 16 telemetry events, but `megapod_join` ships in M5
- **Where:** `conductor/tracks/m4.md:5` (`"all 16 telemetry events appear in Creator Analytics"`); `docs/gdd/10-launch-analytics.md:36` (`"megapod_join"`); `docs/gdd/09-tech-architecture.md:134` (`"MegaPod.luau is an M1 stub ... portal ... hidden until M5"`); `conductor/tracks/m5.md:3`.
- **Why it breaks the build:** Mega-Pod does not run in M4, so `megapod_join` cannot fire (`schema_mismatch_kick` and `profile_lock_fail` also require fault tests), blocking the M4 check.
- **Fix:** Update `conductor/tracks/m4.md:5` to require the 15 V0.9 events (with `megapod_join` verified in M5).

### 7. [Major] "M1 Studio checklist" referenced by GDD 09, GDD 15, and design is missing from `conductor/tracks/m1.md`
- **Where:** `docs/designs/slash-the-jungle-v1.md:156`, `docs/gdd/09-tech-architecture.md:130-131`, and `docs/gdd/15-optimization.md:29` reference `"M1 Studio checklist"` for `Players.MaxPlayers = 12`, `StarterPlayer.CharacterUseJumpPower = false`, Avatar R15 default scales, `Workspace.PlayerScriptsUseInputActionSystem = Enabled`, `LightingStyle = Soft`, and `PrioritizeLightingQuality = false`; `conductor/tracks/m1.md:1-9` omits them.
- **Why it breaks the build:** Rojo cannot set `MaxPlayers` or Avatar Settings, and Lighting settings are non-scriptable. Missing `CharacterUseJumpPower = false` (default `true`) makes Roblox ignore `JumpHeight = 7.2`.
- **Fix:** Add the 6-item Studio checklist directly to `conductor/tracks/m1.md`.

### 8. [Minor] Stale VIP speedup (`8%`) and `sim-v10-results.txt` citation vs sim v11
- **Where:** `docs/gdd/04-economy-progression.md:3` (`"Latest results: docs/research/sim-v10-results.txt (every row below is in that file)"`) vs `66, 68` (`"316.0 | −14%"`, `"191.3 | −48%"`, `sim v11`); `docs/gdd/11-risks-alternatives.md:173` (`"8% instead of 14%"`) vs `228` (`"335.6 → 316.0 min (−14%)"`).
- **Why it breaks the build:** `316.0` and `191.3` are in `sim-v11-results.txt`, not `sim-v10-results.txt`, and `11:173` quotes the old `8%`.
- **Fix:** Cite `sim-v11-results.txt` in `04:3` and update `11:173` to `14%`.

### 9. [Minor] Unapplied `TextScaled` rule in GDD 06, unit slip in `m1.md`, stale key in `economy.json`, and button name in GDD 14
- **Where:** `docs/gdd/06-ux-hud-offers.md:53` (`"fixed TextSize + AutomaticSize. No TextScaled..."`) vs `docs/gdd/15-optimization.md:49` & `11:255` (`"TextScaled with UITextSizeConstraint ... on variable-length labels"`); `conductor/tracks/m1.md:5` (`"indices 50 studs ahead"`); `tools/economy.json:348` (`"recall_still_m": 0.5`); `docs/gdd/14-naming.md:36` (`"Buttons | Slam, Recall, Ultimate"`) vs `06:11-12` (`Skill`, `Recall`, `Jump`).
- **Why it breaks the build:** Builders get conflicting text-sizing rules, ambiguous `CutBatch` test units (columns are metres = 4 studs), a dead key from removed still-hold Recall (`01:18`), and mismatched HUD button names.
- **Fix:** Align `06:53` with `15:49` (never pair `TextScaled` with `AutomaticSize`, `build-refs/input.md:90`); change `m1.md:5` to `"13+ m (50+ studs) ahead"`; delete `recall_still_m` from `tools/economy.json:348`; update `14:36` to `Skill, Recall`.

## Checked and Found Consistent
- **Core math & sim parity (`tools/economy.json`, `tools/econ_sim.py`, GDD `02`/`04`, `slash-the-jungle-v1.md`):** `ColumnHP`, `ColumnCoins`, `BossHP` (`80 × columnHp(100 × zone + 1)`), `SporeDrain`, `SporeCap`, `CoinsPaid`, `RebirthCost`, `DojoPerSec` (`columnCoins(bestDepth + 1)`), `SummonOdds`, `BuyMax`, and `zoneAt` match across docs and `econ_sim.py` (`--test` passes).
- **Roster & naming (`03`, `14`, `economy.json`):** All 11 hero IDs, rarities (`[3, 2, 3, 2, 1]`), Ultimate templates/names, `ftue_epic_id`, `login.day7_first_week`, `starter_hero_id`, and `rootking_eon` override match.
- **Server load order & signals (`09`, `slash-the-jungle-v1.md`):** `Telemetry → PlayerData → LiveOps → Lane → Combat → MegaPod → Summon → Economy → Receipts` is acyclic; `Bootstrap` wires all `Lane` signals.
- **Receipts, Keep Loot & Policy (`03`, `05`, `09`, `CLAUDE.md`):** 15 s profile wait, `LastSavedData.PurchaseIdCache`, `saveAndWait`, `LastKeepLootBag` surviving Rebirth, fail-closed `PolicyService`, and 6 passes / 12 products match `CLAUDE.md` and `build-refs/`.
- **CLAUDE.md HUD, pooling & lint (`06`, `07`, `15`, `selene.toml`):** Top-40% HUD, 2 custom buttons + Jump, ≥ 44 px targets, ≥ 16 px font, WCAG ≥ 4.5 token contrast, CFrame pools, `selene.toml` (`std = "roblox"`), and GDD 15 rule-22 grep regex match.
- **Roblox APIs (`build-refs/` & `create.roblox.com`):** Confirmed `LightingStyle` (`Soft`), `PrioritizeLightingQuality` (`bool`, non-scriptable), `PlayerScriptsUseInputActionSystem` (`Enum.RolloutState`), `Humanoid.HipHeight`, `LogOnboardingFunnelStepEvent` + `Enum.AnalyticsCustomFieldKeys`, `TextChatService.OnIncomingMessage`, `SoundGroup.Volume`, and `Color3:GetContrastRatio`. Still **UNVERIFIED** until Studio/device tests: Rojo 7.8.0 serialization of `PlayerScriptsUseInputActionSystem`, Creator Dashboard ingestion of `warn()` lines, and exact IAS `MoveAction` child name.
