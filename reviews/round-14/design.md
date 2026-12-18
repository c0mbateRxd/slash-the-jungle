# Round 14 Design Critic Review

**Scope audited:** `docs/gdd/00-master.md` through `13-toolchain.md`, `design_draft.md`, `tools/economy.json`, `tools/econ_sim.py`, `docs/research/sim-v8-results.txt`, `docs/LESSONS.md`.  
**Verification:** All pacing medians in `00-master.md` and `04-economy-progression.md`, and all net/DAU revenue bands in `05-monetization.md`, match `sim-v8-results.txt` and `economy.json`. Module load order in `09-tech-architecture.md` and `design_draft.md` has no require cycles.

---

## Findings

### 1. [Blocker] Single-key `LiveOps/Schedule` DataStore bottleneck at scale
* **Files:** `08-liveops-events.md` (§Event switching), `09-tech-architecture.md` (§Folder layout), `economy.json` (`liveops_start_jitter_s: 15`, `liveops_poll_s: 300`, `liveops_poll_jitter_s: 30`)
* **Problem:** At 100K CCU (`max_players: 12` = ~8,333 servers), a publish or update wave causes all servers to call `GetAsync` on **one DataStore key** (`LiveOps/Schedule`) within `0–15 s` (**~555 req/s on one partition**), and steady-state polling hits **~28 req/s** (`1,667 req/min`). Roblox caches `GetAsync` per server (4 s), not across servers, so single-key partition limits (~60–100 reads/min) will throttle and trigger `liveops_fetch_fail` cascades.
* **Concrete fix:** Increase `liveops_start_jitter_s` to `120` (defaults from `Events.luau` cover the first 2 min), increase `liveops_poll_s` to `600` (10 min; `08` already requires writing events `≥ 10 min` before `startUtc`) with `liveops_poll_jitter_s = 120`, and document `MemoryStoreHashMap` migration if CCU exceeds 10K.

### 2. [Major] Unnecessary `Profile:Save()` on every join doubles DataStore write spikes
* **Files:** `04-economy-progression.md` (§Offline Dojo), `design_draft.md` (§Target Files #15 `Economy.luau`)
* **Problem:** `dojoPayoutOnJoin` calls `Profile:Save()` immediately after crediting Dojo coins and setting `LastOnline` "so a crash cannot pay the same hours twice." Because `Coins` and `LastOnline` live in the same `Profile.Data` table, a crash before auto-save rolls back **both** together; double-payout is impossible. Calling `Profile:Save()` on every join doubles `UpdateAsync` writes during mass-rejoin spikes (e.g., Saturday updates).
* **Concrete fix:** Remove the immediate `Profile:Save()` from `dojoPayoutOnJoin` and rely on ProfileStore's auto-save and `BindToClose`.

### 3. [Major] Contradiction on showing Keep Loot + Deep Lungs together vs one card at a time
* **Files:** `06-ux-hud-offers.md` (§Offers without pop-up spam, rows 2 & rules 3–4), `09-tech-architecture.md` (§Networking `ClientEvent`)
* **Problem:** `06` rule 2 states the Deep Lungs card shows "**on the same screen**" as Keep Loot, and `09` says "Keep Loot and Deep Lungs can be viewed together." Conversely, `06` rule 3 says "the client shows them one at a time when no card is open (Keep Loot first)" and rule 4 says "**never more than one product card on screen at a time**." A builder cannot implement both.
* **Concrete fix:** Pick one rule: queue `lungs` to show immediately **after** Keep Loot closes (if not in lane), keeping strictly one product card on screen at a time, and update `06` rule 2 and `09` `ClientEvent`.

### 4. [Major] Unbounded `CutBatch` payload and missing packet-rate drop rule
* **Files:** `02-combat-math.md` (§Server checks), `09-tech-architecture.md` (§Networking `CutBatch`), `economy.json` (`cut_batches_per_s: 5`, `bucket_s: 2`)
* **Problem:** `02` and `09` state the client sends `≤ 5 batches/s`, and `02` only kicks for out-of-range indices. An exploiter sending 10,000 entries inside one `CutBatch` at 5 Hz forces 50,000 loop iterations/s per player before the token bucket drains, and `cut_batches_per_s: 5` has no stated server drop rule.
* **Concrete fix:** In `Lane.onCutBatch`, drop calls exceeding `5` batches per `1 s` window (`cut_batches_per_s`) and cap the `frontIndices` array at `math.ceil(swingsPerSec(20) * bucket_s)` = `8` entries per batch.

### 5. [Major] `MegaPodState.laneHp` wire format unspecified for builder
* **Files:** `01-core-loop.md` (§Mega-Pod), `09-tech-architecture.md` (§Networking `MegaPodState`)
* **Problem:** `MegaPodState` sends `{active, laneHp, podX, carrier, timer}` at `5 Hz` to all 12 clients, but `laneHp`'s type is never defined (60-element array of `0..6` hits vs `{frontIndex, frontHp, frontMaxHp}`). Also, with no `MegaPodDelta`, clients waiting on `5 Hz` `MegaPodState` see up to 200 ms delay on hit feedback.
* **Concrete fix:** Specify `laneHp` as `{frontIndex, frontHp, frontMaxHp}` (since `MegaPod` only ever damages the front column) and play local swing/hit VFX on the client immediately (`09` Rule 2).

### 6. [Minor] `StarterPack` 60 s timer lifecycle and `Deep Lungs` streak reset inconsistency
* **Files:** `06-ux-hud-offers.md` (§Offers without pop-up spam), `design_draft.md` (§Target Files #15 `Economy.luau`)
* **Problem:** `06` does not state that the 60 s post-join `StarterPack` timer must check `Profile:IsActive()` (player may leave before 60 s). Also, `design_draft.md` says the Deep Lungs streak resets on `bank, Recall or Rebirth`, while `06` omits `Rebirth`.
* **Concrete fix:** Guard the 60 s timer with `Profile:IsActive()` and add `Rebirth` to the streak reset list in `06`.
