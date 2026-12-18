# Round 13 Review — Inventive Catalyst Goldfish (Mode: BRAINSTORM)

**Checked:** `00-master.md` through `13-toolchain.md`, `design_draft.md`, `tools/economy.json`, `docs/research/sim-v8-results.txt`, `docs/LESSONS.md`.
**Numbers parity:** `economy.json` values (HP/coin curves, Spore, costs, odds, traits, Rebirth, Dojo, passes, limits) match `01`–`05` and `sim-v8-results.txt` (`24 s` first upgrade, `17.0 min` zone 1 boss, `103.7 min` zone 2 boss, `362.2 min` Rebirth 5, `0.21` offline share).

---

## 1. Technical Contradictions & Inventive Resolutions

### [Major] Receipt Save-Wait Throughput vs. Concurrent Receipt & Auto-Save Contention
- **Where:** `09-tech-architecture.md` (Receipts) & `design_draft.md` (#17 `Receipts.luau`)
- **Contradiction:** Parameter X (crash-safe purchase durability via immediate `Profile:Save()`) vs. Parameter Y (DataStore budget & concurrent `ProcessReceipt` throughput). Each `ProcessReceipt` call independently waits on `inFlight` (`OnSave`/`OnAfterSave`), calls `Profile:Save()`, and yields up to `15 s` (`receipt_wait_s`) polling `LastSavedData`. If a player buys two products rapidly, both receipts wake from `OnAfterSave`, both see their `PurchaseId` missing, and both fire redundant `Profile:Save()` calls; meanwhile `while Profile:IsActive()` polling can miss clean wake-up if `EndSession` fires mid-wait.
- **Inventive Pattern:** **Intermediary + Dynamics (Per-Profile Save Coalescer)** in `PlayerData.luau`. Maintain one `saveRequested` flag and one `savedSignal` (fired on both `OnAfterSave` and `OnSessionEnd`). Receipts append to `PurchaseIdCache`, set `saveRequested = true`, trigger `Profile:Save()` only if `not inFlight`, and yield on `savedSignal` until the ID is in `LastSavedData`, `15 s` elapses, or the session ends. On `OnAfterSave`, if `saveRequested` is still true, clear it and call `Profile:Save()` once.
- **Secondary Trade-off:** Adds ~25 lines of save-coordination state in `PlayerData.luau`.
- **Ideal Final Result (IFR):** N concurrent receipts coalesce into at most 1 queued DataStore save with zero polling loops and deterministic session-end exit.

### [Major] `State` 10 Hz Delta Merging vs. One-Shot Event & Boss Clock Correctness
- **Where:** `09-tech-architecture.md` (Networking: `State`) & `02-combat-math.md` (Bosses)
- **Contradiction:** Parameter X (bandwidth cap `state_hz = 10` via key-merged patches) vs. Parameter Y (lossless delivery of one-shot keys `recall`/`offer` and idle-safe boss weak-point display).
  1. Key-merging patches at `10 Hz` can overwrite a one-shot key or drop order if two events fire within `0.1 s`.
  2. `09` specifies the client shows the boss weak point while `(GetServerTimeNow() − weakStartUtc) % 8 < 2.5`, and sets `weakStartUtc = 0` when idle. When `weakStartUtc == 0`, `GetServerTimeNow() % 8 < 2.5` evaluates **true 31.25% of the time**, showing an active weak point on an untouched boss.
- **Inventive Pattern:** **Extraction / Taking Out** + **Beforehand Cushioning**. In `PlayerData.pushState`, keep one-shot keys (`recall`, `offer`) in an unmerged per-flush queue flushed at `10 Hz`, and guard the client check with `weakStartUtc > 0 and (GetServerTimeNow() − weakStartUtc) % 8 < 2.5`.
- **Secondary Trade-off:** ~15 lines of queue handling in `PlayerData` and `Hud` handling preserved one-shot entries.
- **IFR:** `10 Hz` cap holds without ever dropping one-shot events or falsely lighting an idle boss weak point.

---

## 2. Contradictions Between Files

1. **[Major] Phantom 5-minute offer gap (`11-risks-alternatives.md` vs. `06-ux-hud-offers.md` & `design_draft.md`):**
   `11` (Round 11, line 112) states `OfferRules.luau` "now name[s] `ctx` and which cards are exempt from the 5-min gap", but neither `06` nor `design_draft.md` (#8b) defines any 5-minute gap (`300 s`) or exemptions.
   - **Fix:** Either add `offer_gap_s = 300` to `economy.json` and document the rule + exemptions (`keep_loot`, `crystals`) in `06` and `design_draft.md` #8b, or remove the stale reference in `11`.

2. **[Minor] `Auto` state terminology (`01-core-loop.md` vs. `02-combat-math.md`):**
   `02` (line 100) says "while Auto-Delve is on, regrown columns are skipped", whereas `01` and `09` use three states (`off`, `on`, `retreat`).
   - **Fix:** State explicitly in `02` that regrown columns are skipped whenever `autoDelve ~= "off"` (both `on` and `retreat`), preventing regrown-column cuts during the `10 Hz` `State` lag window when turning back.

---

## 3. Decisions Still Left to the Builder

1. **[Minor] `LoginStreak` UTC-day missed-day check (`04-economy-progression.md`, `09-tech-architecture.md`):** `04` states "a missed day restarts at day 1" without specifying integer UTC day indices (`dayIndex = floor(utc / 86400)`). Using `> 86400 s` would wrongly break streaks on consecutive UTC calendar days. **Fix:** Specify `streak = (todayIndex == lastDayIndex + 1 and streak < 7) and (streak + 1) or 1`.
2. **[Minor] `DailyShop` 00:00 UTC rollover while online (`08-liveops-events.md`, `design_draft.md` #23):** Server resets `DailyShop.bought` only on the next `BuyDailyShop`, so an online client has no trigger to un-grey slots at `00:00 UTC`. **Fix (Self-Service):** `Panels/DailyShop.luau` checks `floor(GetServerTimeNow() / 86400) ~= DailyShop.dayIndex` on open/render and treats `bought` as empty.
3. **[Minor] `applyDash` `recentMaxX` & CFrame axes (`02-combat-math.md`, `09-tech-architecture.md`):** Specify that `Lane.applyDash` updates `recentMaxX = max(recentMaxX, newX)` (so immediate post-dash swings aren't dropped) and preserves the character's current `Y` at `z = 0`.
