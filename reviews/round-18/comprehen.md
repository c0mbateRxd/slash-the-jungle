# Round 18 Review — Comprehension (Mode: BRAINSTORM)

Numbers check: `04-economy-progression.md` milestones, pass speedups (−36% Coins 2×, −12% Lucky, −35% Deep Lungs, −8% VIP, −45% combined), and Dojo 0.24× share match `tools/economy.json` and `docs/research/sim-v10-results.txt`.

## Findings

### 1. [Blocker] Monotonic `FtueStep` drops steps 3 and 4
- **Files:** `docs/gdd/06-ux-hud-offers.md` (FTUE table), `docs/gdd/09-tech-architecture.md` (`ClientEvent`)
- **What is wrong:** `06` orders FTUE steps as Step 3 = first upgrade affordable (24 s sim median), Step 4 = free Epic granted (45 s), Step 5 = first Spore warning at 50% (~12 s). `09` specifies that `ClientEvent` FTUE steps (1, 3, 5) "only move `FtueStep` forward". At ~12 s, Step 5 advances `FtueStep` to 5, causing Step 3 (24 s) and Step 4 (45 s) to be ignored and never logged to `AnalyticsService`.
- **Fix:** Reorder the FTUE funnel by actual chronological order: Step 3 = Spore 50% warning (~12 s), Step 4 = first upgrade affordable (24 s), Step 5 = free Epic granted (45 s); or track steps 3–5 as independent booleans rather than a monotonic integer.

### 2. [Blocker] Missing UI spec for Trait rolling and `TraitScrolls` balance
- **Files:** `docs/gdd/06-ux-hud-offers.md` (Screen layout, HUD), `docs/gdd/03-heroes-summons.md` (Variants and traits), `design_draft.md` (Target File 23)
- **What is wrong:** `03` defines `RollTrait {uid}`, `ConfirmTrait {accept}`, and "the screen shows both" old and new traits, and `06` mentions a saved `PendingTrait` opening the trait confirm on join. However, `06` never specifies which panel houses the "Roll Trait" button (Squad? Hero detail modal?), where the player's `TraitScrolls` balance is shown (top bar shows only Coins and Gems; Summon header shows Crystals), or the layout of the Keep/Discard confirm card. A builder must invent this UI.
- **Fix:** Specify a hero detail modal opened by tapping any owned hero in `Panels/Squad.luau` (or `Index`), displaying current `TraitScrolls`, a "Roll Trait (1 Scroll)" button, and the Keep/Discard confirm card comparing current vs rolled `HeroBonus`.

### 3. [Major] Contradiction on restricted-market Starter Pack grant
- **Files:** `docs/gdd/05-monetization.md` (Developer products, line 37 vs line 30), `docs/gdd/03-heroes-summons.md` (Two currencies), `design_draft.md` (CUJ 4, Target File 5)
- **What is wrong:** `05` line 37 states for restricted markets: "The Starter Pack grants only its hero and coins", whereas `05` line 30, `03` line 39, and `design_draft.md` lines 70 & 172 state it grants **only its hero** (no Crystals, no Gems, no coins). No Starter Pack coin amount exists in `Economy.json` or `Products.luau`.
- **Fix:** Remove "and coins" from `05` line 37 so all files agree: restricted players receive `kaida_emberfang` only.

### 4. [Major] M1–M4 soft launch lacks `LiveOps` stub and `Events.luau` `codes` key
- **Files:** `docs/gdd/00-master.md` (Launch scope), `docs/gdd/09-tech-architecture.md` (Folder layout, Networking), `design_draft.md` (Target Files 5, 18)
- **What is wrong:** `00-master.md` defers `LiveOps.luau` and `MegaPod.luau` (M5) until after the soft-launch gate, yet `09` places `LiveOps` in the M1–M4 require chain before `Lane`, `Summon`, `Economy`, and `Receipts` (which call `LiveOps.current()`, `isEnabled()`, `grantServerLuck()`). Additionally, `00-master.md` says soft launch uses "codes from the `Events.luau` defaults table", but `Events.luau` in `09` and `design_draft.md` defines no `codes` field.
- **Fix:** Include a minimal `LiveOps.luau` stub in M1 (returning `Events.luau` defaults, `isEnabled() -> false`, `grantServerLuck` no-op) and add `codes = {}` to `Events.luau`.

### 5. [Major] `InitState` plays FTUE Epic reveal before `FirstBankDone`
- **Files:** `docs/gdd/09-tech-architecture.md` (`InitState`), `docs/gdd/04-economy-progression.md` (Currencies: Free summons)
- **What is wrong:** `04` states the 45 s FTUE Epic plays its full reveal "at the first bank (or, if the player banked before 45 s, at the next hub return or join)". `09` sends `SummonResult` right after `InitState` whenever `FtueEpicGranted and not FtueEpicRevealed`, without checking `FirstBankDone`. A player who receives Ryo at 45 s and disconnects before banking will see the reveal at join before their first bank.
- **Fix:** Gate the join `SummonResult` check in `09` and `design_draft.md` on `FtueEpicGranted and not FtueEpicRevealed and FirstBankDone`.

### 6. [Minor] Undefined display location for Rebirth 4 `title_tag` and minor `design_draft.md` omissions
- **Files:** `docs/gdd/04-economy-progression.md` (Rebirth), `docs/gdd/06-ux-hud-offers.md` (Offers item 1), `design_draft.md` (Target Files 12, 13)
- **What is wrong:** `04` lists Rebirth 4's cosmetic as `title_tag` ("`Hud` the title") without specifying whether it renders in chat (like VIP's `TextChatService` tag), overhead, or a HUD label, or what text it shows. Separately, `06` line 80 guards `PendingKeepLootBag > 0` with `FirstBankDone == false`, which is unreachable because `01` banks free before `FirstBankDone`. In `design_draft.md`, `Lane` state (line 207) omits `podsCollected`, and `PlayerData.pushState` (line 203) omits the one-shot `outOfSpore` key.
- **Fix:** Specify `title_tag` placement/format (e.g., `[R4]` chat tag or overhead label) in `04`, drop the dead `FirstBankDone` Keep Loot guard in `06`, and add `podsCollected` and `outOfSpore` to `design_draft.md`.
