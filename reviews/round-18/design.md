# Round 18 Review — Design Critic (Mode: BRAINSTORM)

## 1. [Major] FTUE funnel steps fire out of chronological order
- **Scope:** `docs/gdd/06-ux-hud-offers.md` (FTUE), `docs/gdd/09-tech-architecture.md` (`ClientEvent`), `design_draft.md` (CUJ 1).
- **Issue:** Step 5 (Spore 50% warning) triggers at `~0:12`, before Step 3 (first upgrade affordable, `24 s` sim median) and Step 4 (`45 s` free Epic). Because `09` says client-sent `ftue` steps `(1, 3, 5)` "only move `FtueStep` forward", reaching Step 5 at `12 s` advances `FtueStep` to 5 and silently drops Step 3 (and Step 4 if gated on `FtueStep < 4`), breaking the sequential `LogOnboardingFunnelStepEvent` funnel (`10-launch-analytics.md`) and contradicting CUJ 1 ("`ftue_step` 1–8 fire in order").
- **Fix:** Reorder FTUE steps chronologically: Step 3 = `~0:12` Spore warning, Step 4 = `~24 s` upgrade affordable, Step 5 = `45 s` Epic grant (or log steps 3–5 via independent booleans so fast/slow runs never drop a funnel step).

## 2. [Major] V0.9 soft-launch stubs missing for codes, notes, and Auto-Delve UI
- **Scope:** `docs/gdd/00-master.md` (Launch scope), `docs/gdd/06-ux-hud-offers.md` (Screen layout), `docs/gdd/09-tech-architecture.md` (`Events.luau`).
- **Issue:** `00` ships `codes from the Events.luau defaults table` in V0.9 (M1–M4) while deferring `LiveOps` to M5. However, `Events.luau` in `09` and `design_draft.md` defines no `codes` or `notes` keys, leaving `RedeemCode` and the More drawer's Update Notes (`notes {version, text}`) undefined in V0.9. Likewise, `06` shows the Auto-Delve toggle in Upgrades after Zone 1 boss, even though `00` makes `Lane.setAutoDelve` a no-op until M5.
- **Fix:** Add `codes = {}` and `notes = {version = 0, text = ""}` to `Events.luau` in M1, and hide the Update Notes dot and Auto-Delve toggle behind an M5 flag until M5 ships.

## 3. [Major] Restricted-market Starter Pack contradiction
- **Scope:** `docs/gdd/03-heroes-summons.md` (Two currencies), `docs/gdd/05-monetization.md` (Restricted markets), `design_draft.md` (CUJ 4, `Products.luau`).
- **Issue:** `03`, `design_draft.md`, and `Products.luau` state that for `ArePaidRandomItemsRestricted` players, the 49 R$ Starter Pack grants only `kaida_emberfang` (no Crystals/Gems). `05` ("Restricted markets") instead says it "grants only its hero and coins", with no coin amount or formula anywhere in `economy.json`.
- **Fix:** Remove "and coins" from `05-monetization.md` so all files match `Products.luau`.

## 4. [Major] `dash` Ultimate boss kill bypasses boss-kill rewards
- **Scope:** `docs/gdd/02-combat-math.md` (Ultimates, Bosses), `design_draft.md` (`Combat.luau`, `Lane.luau`).
- **Issue:** `02` ("Bosses") says "`dash` kills go through the same `killColumn` as `CutBatch`", while "Ultimates" says a living boss at the end of a dash takes `3 × rarity_mult × SwingDamage × cut_width` once. If that hit kills the boss, `killColumn` will not grant the `×7` Blade Tier, `150` first-kill Gems, `5` Trait Scrolls, `ZoneCleared` increment, or `onBossKill`.
- **Fix:** Route Ultimate boss damage (`dash`, `slash`, `projectile`) through `Lane.damageBoss`, triggering `killBoss` when boss HP ≤ 0.

## 5. [Major] `LiveOps/Schedule` single-key read spike at Saturday publish
- **Scope:** `docs/gdd/08-liveops-events.md` (Event switching), `docs/gdd/10-launch-analytics.md`.
- **Issue:** `08` budgets 8,000 servers at `1.5 MB/min` steady-state, but on a Saturday `minPlaceVersion` rollout at 100K CCU (`~8,333` servers at `MaxPlayers = 12`), every server boots within `liveops_start_jitter_s = 120 s`, reading `≤ 2 KB` each (`~8.3 MB/min`) against an **UNVERIFIED** `25 MB/min` per-key limit. Three failures in a row drop Admin Abuse, Blood Bloom, and codes back to `Events.luau` defaults.
- **Fix:** Verify the DataStore per-key read limit in M1/M5; if throttled, increase `liveops_start_jitter_s` from `120` to `300` s (cuts boot read rate 2.5× to `~3.3 MB/min`).

## 6. [Minor] `LaneView` 40 m part pool drops regrowth state on long retreats
- **Scope:** `docs/gdd/09-tech-architecture.md` (Performance), `design_draft.md` (`LaneView.luau`).
- **Issue:** `LaneView` pools 1 part per metre over a `40 m` window (`lane_view.window_m = 40`). Beyond `40 m`, killed columns are recycled; if `dead`/`regrowAt` lives only on the pooled Parts, columns re-entering the window on retreat render as full-HP fresh vines.
- **Fix:** Maintain a client table `columnState[index] = {dead, regrowAt, hpFraction}` (cleared on hub return) and rebind pooled Parts from it.

## 7. [Minor] Ambiguous "collapses twice" rule for offer cards
- **Scope:** `docs/gdd/06-ux-hud-offers.md` (Screen layout, Offers).
- **Issue:** `06` says an open offer card "stays collapsed for the session if the player collapses it twice", but `OfferRules.canShow(trigger, ctx)` has no collapse counter, and `Starter Pack` (1/account), `Deep Lungs` (1/day), and `2× Coins` (1/session) never appear twice in one session.
- **Fix:** Remove the "collapses twice" clause from `06` (or restrict it to the auto-opening Upgrades side panel).

## 8. [Minor] `PromptGamePassPurchaseFinished` module ownership
- **Scope:** `docs/gdd/09-tech-architecture.md` (Data), `design_draft.md` (`Receipts.luau`).
- **Issue:** `09` puts `PromptGamePassPurchaseFinished` in `PlayerData` (load order 2), which cannot require `Economy` (8) to call `recordOfferBuy` for `coins2x`. `design_draft.md` puts it in `Receipts` (9).
- **Fix:** Specify in `09` that `Receipts.luau` owns `PromptGamePassPurchaseFinished`.
