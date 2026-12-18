# Round 15 Review — Comprehension (Naive Reader)

## 1. Major: Contradictory `LiveOps/Schedule` poll interval and event lead time
- **Files:** `docs/gdd/08-liveops-events.md` ("Event switching without republishing"), `docs/gdd/11-risks-alternatives.md` (lines 45, 122), `design_draft.md` (CUJ 6, line 80), `tools/economy.json` (`liveops_poll_s`).
- **Problem:** `08-liveops-events.md` and `economy.json` (`liveops_poll_s: 600`, `liveops_poll_jitter_s: 120`) specify a **10-min** poll (+ 0–120 s jitter, up to 12 min) and writing events **≥ 15 min** before `startUtc`. Meanwhile, `11-risks-alternatives.md` still cites a **5-min** poll and **≥ 10 min** lead time, and `design_draft.md` CUJ 6 says **"within 5 min if written later than 10 min before it"**.
- **Fix:** Update `11-risks-alternatives.md` (lines 45, 122) and `design_draft.md` CUJ 6 to **10 min** poll (`liveops_poll_s = 600`) and **≥ 15 min** lead time (up to 12 min delay if written late).

## 2. Major: `ClientEvent` `ftue` payload type is unspecified
- **Files:** `docs/gdd/09-tech-architecture.md` (Networking, `ClientEvent`), `docs/gdd/10-launch-analytics.md` (Telemetry, `ftue_step`).
- **Problem:** `09-tech-architecture.md` defines `ClientEvent` as `{kind = "ftue" | "offer_view", value}` and says client steps `(1, 3, 5)` move `FtueStep` forward, while `10-launch-analytics.md` lists both `step 1–8` and string names (`spawn`, `upgrade_affordable`, `spore_warning`). A builder must guess whether `value` is an integer (`1 | 3 | 5`) or a step-name string.
- **Fix:** Specify in `09-tech-architecture.md` (`ClientEvent`) that `value` for `kind = "ftue"` is an integer `1 | 3 | 5` (matching `FtueStep`), and the server maps steps `1–8` to the `10-launch-analytics.md` step names when logging `LogOnboardingFunnelStepEvent`.

## 3. Major: `PendingKeepLootBag > 0` on join when `FirstBankDone` is false
- **Files:** `docs/gdd/06-ux-hud-offers.md` ("Offers without pop-up spam" §1), `docs/gdd/09-tech-architecture.md` (Data, `PendingKeepLootBag`).
- **Problem:** `06-ux-hud-offers.md` skips the join card while `FirstBankDone` is `false` so nothing covers the FTUE, then states: "After the card, a saved `PendingKeepLootBag` > 0 opens the Keep Loot screen." If a player runs out of Spore before their first bank (`FirstBankDone == false`) and rejoins, it is ambiguous whether Keep Loot opens over the FTUE or is suppressed.
- **Fix:** State in `06-ux-hud-offers.md` §1 (and `09-tech-architecture.md`) that `PendingKeepLootBag` is cleared on join while `FirstBankDone` is `false` (or not set before `FirstBankDone`), so FTUE is never covered.

## 4. Major: `skipBelow` range `1–6` vs rarity IDs `1–5`
- **Files:** `docs/gdd/06-ux-hud-offers.md` (Settings), `docs/gdd/09-tech-architecture.md` (Networking, `UpdateSetting`).
- **Problem:** `06-ux-hud-offers.md` defines rarity IDs `1–5` (`1 Rare` … `5 Secret`) and says the Skip Summon Animation pass skips every reveal regardless of `skipBelow`. `09-tech-architecture.md` validates `skipBelow` as integer `1–6` without defining `1` (skip none) or `6` (skip all, including Secret).
- **Fix:** Document `1 = None` and `6 = All` in `06-ux-hud-offers.md` Settings, or restrict `UpdateSetting` to `1–5` if the pass overrides it unconditionally.

## 5. Major: `addHero` auto-equip into empty squad slots is hidden in FTUE
- **Files:** `docs/gdd/03-heroes-summons.md` ("Duplicates and storage"), `docs/gdd/06-ux-hud-offers.md` (FTUE step 8), `design_draft.md` (`Summon.luau`).
- **Problem:** `06-ux-hud-offers.md` step 8 mentions "(any new hero does [join an empty squad slot] while a slot is free)", but neither `03-heroes-summons.md` nor `design_draft.md` (`Summon.luau`) includes auto-equip in `addHero`.
- **Fix:** State in `03-heroes-summons.md` and `design_draft.md` (`Summon.luau`) that when `addHero` creates a new entry (not a star merge or overflow) and `#Squad < squad_limit` (3, or 4 with `+1 Squad Slot`), it appends `uid` to `Squad`.

## 6. Major: Mega-Pod spawns at `x = 0.5 m` inside colliding column 1
- **Files:** `docs/gdd/01-core-loop.md` (Mega-Pod), `docs/gdd/02-combat-math.md` (Units, Server checks).
- **Problem:** Column 1 spans `x ∈ [0, 1]` and the client gives living columns collision (`02-combat-math.md`), yet Mega-Pod spawns entrants at `x = 0.5 m` ("inside column 1", `01-core-loop.md`). Enabling collision on column 1 traps the spawning character inside a solid part.
- **Fix:** State in `01-core-loop.md` and `09-tech-architecture.md` (`LaneView`) that Mega-Pod columns have `CanCollide = false` while `serverX` is inside/past them (specifically column 1 does not collide at `x = 0.5 m`).

## 7. Minor: Ambiguous wording, red-dot contradiction, and missing asset/milestone map
- **Boss Spore phrasing (`01-core-loop.md` line 14):** "The fight uses the Spore left after keeping enough for the walk home" reads like a system reservation rather than player advice (`02-combat-math.md` line 58). Reword to: "Save enough Spore for the walk home, or risk an out-of-Spore loss."
- **Red-dot rule (`06-ux-hud-offers.md` lines 33 vs 58):** Line 58 says red dots appear *only* for free claims, while line 33 puts one on Update notes / More `[≡]`. Add "plus unread Update notes" to line 58.
- **Daily Shop reveal (`08-liveops-events.md` / `09-tech-architecture.md`):** Clarify whether `SummonResult` from `BuyDailyShop` slots 3–4 plays the reveal overlay over Shop and respects `skipBelow`.
- **Assets & Milestones (`09-tech-architecture.md` line 120, `design_draft.md`):** List which models live in `ReplicatedStorage.Assets` (bosses, pods, chibi hero rig, vines, thorns) vs code-built parts, and summarize M1–M5 scopes in `00-master.md` or `design_draft.md`.
