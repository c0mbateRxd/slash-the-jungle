# Round 10 Comprehension Review (`comprehension` lens)

Reading `00-master.md`–`13-toolchain.md` and `design_draft.md` against `economy.json` and `econ_sim.py` as a fresh builder: math and server-check specs are clear, but several UI flows, state transitions, and edge cases leave decisions open or contradict across files.

### 1. [Blocker] FTUE Epic condition can permanently skip Ryo Thunderstep
- **Files:** `04-economy-progression.md` (Currencies), `09-tech-architecture.md` (Networking: `ClientEvent`), `06-ux-hud-offers.md` (FTUE).
- **Issue:** `04` grants the 45 s Epic (`ftue_epic_id`) at 45 s of play *"if `FtueStep` < 4"*. `09` sets `FtueStep = 6` on first bank and only moves `FtueStep` forward. A player who banks before 45 s hits `FtueStep = 6`, making `FtueStep < 4` false and skipping the Epic permanently. `04` also leaves unstated when the full reveal plays if the player already banked before 45 s or runs out of Spore before banking.
- **Fix:** Add `FtueEpicGranted` `[false]` to `DataSchema.luau` (`09` Data). Grant `ryo_thunderstep` once at 45 s whenever `not FtueEpicGranted`, regardless of `FtueStep`. Play `SummonResult` at first bank, or on the next hub return/join if `FirstBankDone` is already true.

### 2. [Major] `DailyShop` has no UI entry point
- **Files:** `06-ux-hud-offers.md` (Screen layout), `08-liveops-events.md` (Specs), `design_draft.md` (#23).
- **Issue:** `08` specifies a 4-slot Daily Shop (`BuyDailyShop {slot}`) and `design_draft.md` schedules `Panels/DailyShop.luau` for M5, but `06` lists only 4 hub buttons (`Upgrades`, `Summon`, `Squad`, `Shop`) and 4 `More` items (`Settings`, `Codes`, `Index`, `Update notes`). Nothing states where the player opens `DailyShop`.
- **Fix:** Specify in `06` and `design_draft.md` that `DailyShop` is a **"Daily"** tab inside `Shop` (shown when `LiveOps.isEnabled("daily_shop")`), with no red dot since slots cost Gems (`06` red-dot rule).

### 3. [Major] Starter Pack `offer = "starter"` lacks a guaranteed host screen
- **Files:** `06-ux-hud-offers.md` (Offers: table & rule 1–2).
- **Issue:** `06` requires offers to appear *"inside a screen that appears anyway"*, and starts the 24 h `StarterPack.shownUtc` timer on *"First return to the hub (or join) after the first zone 1 boss kill, at least 60 s after join"*. If the player Recalls, has `Upgrades` auto-open disabled (collapsed twice), or joins with no Dojo/login card, no screen opens automatically while `shownUtc` starts ticking.
- **Fix:** In `06`, set `StarterPack.shownUtc` and send `offer = "starter"` only when an auto-opening screen actually opens (`Upgrades` on bank, `OutOfSpore`, or `Join` card), or let `offer = "starter"` open `Shop`'s Starter card once on that return.

### 4. [Major] Keep Loot `×` close vs `PendingKeepLootBag` and stale `video` reference
- **Files:** `06-ux-hud-offers.md` (Offers rule 4), `09-tech-architecture.md` (Data: `Daily`).
- **Issue:** `06` says every card closes with a 44 px `×`. `09` says `PendingKeepLootBag` is cleared *"by decline, video, receipt, or the next delve"*. First, `video` was cut from V1 in round 9 (`11-risks-alternatives.md`). Second, if `×` closes Keep Loot without firing `KeepLoot {choice = "decline"}`, `PendingKeepLootBag > 0` re-opens Keep Loot on next join (`06` rule 1).
- **Fix:** Remove `video` from `09` `PendingKeepLootBag`. State in `06` and `09` that tapping `×` on Keep Loot fires `KeepLoot {choice = "decline"}` and clears `PendingKeepLootBag = 0`.

### 5. [Major] Auto-Delve "skips regrown columns" is unimplemented in `LaneView`
- **Files:** `01-core-loop.md` (Auto-Delve), `design_draft.md` (#21, #22).
- **Issue:** `01` says Auto-Delve *"skips bosses, Ultimates, pods and regrown columns"*, while `Autopilot` only controls `Move` and `Jump`. Because auto-swing triggers when walking near vines, `LaneView` will still send `CutBatch` for regrown columns during `State.autoDelve == "retreat"`.
- **Fix:** State in `09` and `design_draft.md` (#22) that `LaneView` suppresses `CutBatch` while `State.autoDelve == "retreat"`.

### 6. [Minor] Open builder decisions and undefined acronym
- **Files:** `00-master.md`, `01-core-loop.md`, `02-combat-math.md`, `05-monetization.md`, `06-ux-hud-offers.md`, `11-risks-alternatives.md`.
- **Issue:**
  1. **Boss Coins:** `econ_sim.py` (lines 64–69) pays `0` Coins on boss kill, but `01`/`02` never state this.
  2. **Slam Ultimate charge:** `02` defines charge for column cuts (`1%`) and Ultimates (`0%`), leaving Slam kills unspecified.
  3. **Summon buttons:** `06` says 2 taps (`Summon → ×1/×10`), while `09` `Summon {currency, count}` accepts `gems` and `crystals`; UI layout (4 buttons vs toggle) is unspecified.
  4. **Boost timers:** `03`/`05`/`08` track `Potions`, `serverLuckUntil`, and `Blood Bloom`, but `06` HUD does not say where active timers show.
  5. **Index panel:** `06`/`09` define `SeenHeroes` and `MarkHeroSeen`, without describing `Panels/Index.luau` layout.
  6. **Acronym:** `11` line 24 uses `AFS X` without defining it in `00-master.md` Glossary.
- **Fix:** State in `02`: bosses pay `0` Coins; Slam kills give `0%` (or `1%`) charge. Specify in `06`: Summon shows 2 Gem buttons (`×1`, `×10`) + 2 Crystal buttons (`×1`, `×10`, hidden when restricted); active boost timers appear as chips under the Summon header (Blood Bloom also in the top bar); `Index` is an 8-card grid (silhouette if unowned, plus shiny/star badges). Add `AFS X` to `00-master.md` Glossary.
