# Pre-build consistency audit: Slash the Jungle (M1–M5)

Scope: LESSONS, GDD 00–15, build design, conductor files and tracks, economy.json, CLAUDE.md, skills.md and build-refs. Line numbers are per file. I re-ran `python tools/econ_sim.py --test` (passes) and `python tools/econ_sim.py 30 10`; the output matches the 04 pacing table exactly.
**No Blockers. 7 Major, 10 Minor.**

## Major

**1. Bootstrap and SelfTest at M1 require modules that do not exist until M2–M4.**
- `designs/slash-the-jungle-v1.md:235` (item 20, [M1]): "Bootstrap requires modules in order (Remotes, Telemetry, PlayerData, LiveOps, Lane, Combat, MegaPod, Summon, Economy, Receipts)". SelfTest also checks `Heroes.luau` and `Products.luau` ids and calls `SummonOdds` and `OfferRules`.
- Those arrive in M2 (Combat, Economy), M3 (Summon, SummonOdds, Heroes) and M4 (Receipts, OfferRules, Products): items 5, 7, 8b, 14–17.
- Only LiveOps and MegaPod have M1 stubs (09:134). `m1.md:5` needs a passing self-test.
- Why it breaks: the M1 builder either gets a require error or invents stubs.
- Fix: add one sentence to item 20 and 09: "Bootstrap and SelfTest load a module only if it exists (`FindFirstChild`); each milestone adds its own checks." Or list stubs for Combat, Summon, Economy and Receipts in M1.

**2. M4 "all 16 telemetry events appear" cannot be met.**
- `m4.md:5`; `10-launch-analytics.md:39` ("16 event names").
- `megapod_join` is only logged by MegaPod, which is an M5 stub. `schema_mismatch_kick` and `profile_lock_fail` need a forced fault.
- Fix: M4 reads "the 13 events reachable in M4 appear; the other 3 are asserted by `Telemetry` self-test only (M5 for `megapod_join`)". Or name the fault injections.

**3. M4 "2 hero rows are in Economy.json" names the wrong file and omits a mandatory sim rerun.**
- `m4.md:5`. Hero rows live in `Config/Heroes.luau` (design:172, 03 roster table). Economy.json holds only the `roster` counts.
- Which two heroes, rarities and Ultimate templates are never defined. 08:20 and 04:56 only say "2 hero rows".
- LESSONS ("Any roster or Dojo change: rerun the sim…") requires an offline ÷ active check; M4 asks only for a 3-zone run.
- Fix: M4 reads "2 rows in `Heroes.luau` plus the new `roster` in Economy.json; sim run at 60, 20 and 10 min/day shows offline ÷ active ≤ 0.25, 0.5 and 0.5". Define the two heroes in 03 (name, rarity, template, per 14 rules).

**4. The hero rig is specified two incompatible ways.**
- `12-art-style.md:8`: "`Motor6D` joints and an `AnimationController` + `Animator` (3 shared clips…)" and, in the same sentence, "no Motor6D, no Humanoid… `Fx` poses them by CFrame".
- `15-optimization.md:38` (rule 9) says AnimationController + Animator. `build-refs/art.md:5` flags this exact conflict ("Both work: path A… path B…").
- `15:36` (rule 7) makes every pooled part `Anchored = true`; the 12 lead-hero proxies are pooled. Whether Motor6D animation moves anchored parts is **UNVERIFIED**.
- Fix: pick path B (adopted in 11:238) and delete the "no Motor6D… poses them by CFrame" clause in 12:8. Exempt rig parts from the `Anchored` rule in 15:36, or test it first.

**5. M4 track mandates a tool the adopted trim removed.**
- `m4.md:7`: "Connect roblox-analytics-mcp per docs/process/skills.md (read-only key…)".
- `skills.md:44–48` and `11:255` say outside tools are added only for a real snag. `11:250` still says "analytics MCP at M4".
- Fix: change `m4.md:7` to "No new tools by default (skills.md)" like `m2.md:7`, and fix 11:250.

**6. Specified features have no milestone.**
- Grep of `conductor/tracks/*` finds none of these: the 5 Rebirth cosmetics (04:29), the 150 m "Deep Marsh" toast and title, hub archway, Dojo mat and Rebirth banner (01:48), parallax layers (12:22), and the three one-time hints `Hints{jump,skill,boss}` (06:111).
- Why it breaks: a builder following the tracks never builds them; the author later finds them missing at the soft-launch gate.
- Fix: one line each. Hints (jump, boss) and cosmetics to M2; skill hint to M3; hub dressing and landmark to M4; parallax to M2.

**7. Gameplay and UI numbers have no config home, against CLAUDE.md "No magic numbers outside src/shared/Config".**
- Examples: Spore yellow at 50% (01:10; only the red 30% exists as `recall.red_spore_frac`); thumbstick snap `|x| > 0.25` (design:239); 24 damage billboards and `MaxDistance` 60 (09, 12, 15); button sizes 72 and 60 px and `UIScale` 0.9 (06:11, 06); hit-stop 40 ms (07:37); combo cap 12, 1.2 s reset, 4 voices, 30 ms retrigger (07); 4% damage-number growth per Blade level (12).
- Builders must hardcode them or invent keys differently per module. LESSONS also says to write the number into config first.
- Fix: add a `ui`/`fx` block to Economy.json (or `Config/Ui.luau` in the 09 folder list) with these keys.

## Minor

**8. Stale collision rule.** `02-combat-math.md:93`: "On the client only columns ahead of the player collide". 02:87 and 15:36 say vine parts never collide; the barrier part blocks. Logged as fixed in 11:255 (adopted in the second review but not applied here). Fix: "No vine part collides; regrown columns never block a retreat."

**9. `lowGfx = "auto"` compares an enum to a number.** `06-ux-hud-offers.md:67`: "on if `UserGameSettings.SavedQualityLevel` ≤ 3". `SavedQualityLevel` is an `Enum.SavedQualitySetting` (levels 1–10 or Automatic; `settings-2026-12.md:35`), so a number compare errors. If Automatic is value 0 (**UNVERIFIED**), most phones on default quality would get low graphics. Fix: compare `.Value` and treat Automatic as off, or key `auto` on `UserInputService.TouchEnabled` plus a measured frame time.

**10. Frame-time and measurement wording differs.**
- 16.6 ms: `m1.md:5`, `m5.md:5`, 09:125, design:30 and :263. 16.7 ms: `m1.md:9`, 15:13. Pick one.
- Emulator vs real phone: `m1.md:5` ("phone-sized viewport"), `m5.md:5` ("phone emulator"), design:30 and :263 vs `15:9` ("the Studio Device Emulator does not simulate memory or GPU speed") and `m5.md:8`.
- A local 12-player Studio server on a PC does not measure phone frames. Fix: Done-when uses MicroProfiler on the test phone, 16.7 ms.

**11. Dropped-Recall-hold leftovers.** `tools/economy.json:348` `limits.recall_still_m` and the `recallStart` state in design:207. 01:18 and 09 describe a one-tap Recall only. Fix: delete both.

**12. Names that differ from GDD 14.**
- 14:36 lists the buttons as "Slam, Recall, Ultimate"; 06:11, 09 and 01 use Skill and Recall (Slam is a Jump press).
- The pass is "2× Amber" (14, design:172) but still "2× Coins" at 05:18, 06:88, 04:63, 04:68 and 04:70.
- Fix: 14:36 reads "Skill (fires the Ultimate), Recall"; rename the pass in 04, 05 and 06.

**13. Stale FTUE number.** `04-economy-progression.md:21`: free summon ready "for FTUE step 7". Step 7 is the Epic grant; the first real summon is step 8 (06:106–107).

**14. Stale week scope.** `08-liveops-events.md:36`: "Week 2–3 **Code** items are M5". Week 3 is the season pass, which is not in M5; `m5.md:3` and design:12 say weeks 1–2. LESSONS records the same drift. Fix: "Week 1–2".

**15. `conductor/tech-stack.md:5`** says ProfileStore 1.0.3 is "vendored at src/server/Data/ProfileStore.luau". `src/` holds only `.gitkeep`. It is M1 item 10, but M1's Scope line (`m1.md:3`) does not list vendoring from a pinned commit (09:113). Fix: change tech-stack to "to vendor in M1" and add it to `m1.md:3`.

**16. Sim file labels.** `sim-v11-results.txt` first block has no `owned=` label. It is the VIP row (316.0), and it shows offline ÷ active 0.33. Guardrail 7's test (00:55) only covers the no-pass run. Fix: label the block `owned=vip`; add "no-pass run" to the guardrail test text.

**17. UNVERIFIED API uses (no build-ref covers them):** `StyleSheet` and `StyleRule` built from script (06:54, design:247); "native drop shadows" (06:50); server-side `Humanoid.StateChanged` for the airborne check (02:68); R15 `HipHeight = max(0, 3 − rootPart.Size.Y / 2)` giving a root at y = 3 (design:207; build-refs/input.md:65 says R15 presets vary); Rojo applying `PlayerScriptsUseInputActionSystem` (build-refs/ui.md:76; already hedged with a Studio checklist). Test each in M1/M2.

## Checked and consistent

- Every GDD value I traced matches `economy.json`: HP, coins, drain, blade, swing and cut width; boss weak point and slam; Ultimate templates, ranges and rarity multipliers; hazards and pods; odds (sum 1.0000) and traits (sum 1.0); luck cap and odds at cap (49.6/13.3/33.3/3.67/0.067%); Rebirth cost and add; Dojo slots, rate and cap; Mega-Pod; Auto-Delve; Recall; limits and rate limits; daily shop.
- Pacing table (04) equals the sim output. Pass sum 1,744 R$; 6 passes and 12 products; 16 telemetry names; roster [3,2,3,2,1] = 11 heroes; hero ids match `ftue_epic_id`, `starter_hero_id`, day-7 hero and `rootking_eon`.
- Module load order is acyclic and Lane's dependencies are earlier modules; the signal wiring through Bootstrap follows LESSONS.
- Receipt flow is identical in CLAUDE.md, 09 and design item 17. The `Players.MaxPlayers` setting is correctly kept out of Rojo. `ScreenInsets.CoreUISafeInsets`, the `RolloutState` type, `JumpHeight` with `UseJumpPower = false`, the `PlaneConstraint` axis and `LogOnboardingFunnelStepEvent` match build-refs.
- Adopted fixes confirmed applied: retreat swing (01, design:243), 3-Part clusters (09, m1), Workspace property, POSIX grep, Recall as a red-Spore rescue only (01, 06, 09, design), Tier 3 ×49, `TextScaled` scope (06, 15), "weeks 1–2" in the tracks and design, M3 perf check off the Mega-Pod.
- Naming length limits and same-rarity first sounds pass. HUD rules (2 combat buttons + Jump, ≥ 44 px targets, ≥ 16 px font) agree between CLAUDE.md and 06.
- Dependency order otherwise holds: M2 FTUE steps 1–6 need no heroes; M3 step 8 can use the 50 first-bank Gems.
