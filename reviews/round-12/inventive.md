# Round 12 Review — Inventive Catalyst (TRIZ, Mode: BRAINSTORM)

## 1. Technical Contradictions & Inventive Resolutions

### [Major] Dual-Lane Coupling in `Lane.luau`
- **Files:** `docs/gdd/09-tech-architecture.md` (Folder layout, Mega-Pod rules), `design_draft.md` (#13 `Lane.luau`, #18 `MegaPod.luau`).
- **Contradiction:** Reusing `Lane`'s `serverX` anti-exploit clamp for Mega-Pod (safety) degrades `Lane`'s modularity, forcing `if not inMegaPod` branches across Spore, hazards, Recall, Slam, Ultimates, and banking, plus `Lane.setMegaPod(player, on, frontX)` state injection on every column kill.
- **Pattern:** **Extraction / Taking Out** + **Intermediary**. Extract 1D character clamping (`serverX`, `recentMinX`/`recentMaxX`, `maxSpeed`, `frontLimitX`, `teleportGraceUntil`, `PlaneConstraint` z-offset) into `MovementClamp.luau` (before `Lane` and `MegaPod` in load order). Both modules attach/detach bounds without `Lane` knowing `inMegaPod` or `megaFrontX`.
- **Secondary Trade-off:** One extra module boundary (`MovementClamp`) and explicit attach/detach calls on portal entry/exit.
- **IFR:** Personal delve logic has zero Mega-Pod conditionals while Mega-Pod retains full `serverX` clamping.

### [Major] `LiveOps/Schedule` Polling Latency vs. DataStore Budget
- **Files:** `docs/gdd/08-liveops-events.md` (Event switching), `design_draft.md` (CUJ 6, Data and rollout).
- **Contradiction:** Limiting DataStore reads across 8,000 servers (`300 + 0–30 s` polling) creates a 5.5-minute blind window for emergency feature-flag rollbacks, ad-hoc events, and codes.
- **Pattern:** **Inversion** + **Self-Service**. Keep the 5-min `GetAsync` poll as a self-healing fallback, and invert live updates: the Open Cloud publish script sends one `MessagingService` invalidation signal (`LiveOpsUpdated`), triggering servers to `GetAsync` after `0–30 s` jitter (`liveops_poll_jitter_s`).
- **Secondary Trade-off:** Requires `MessagingService:SubscribeAsync` and `universe-messaging` Open Cloud scope; jittered fetch prevents `GetAsync` thundering herds.
- **IFR:** Schedule edits and rollbacks propagate within `≤ 30 s` on change, with zero extra idle polling.

### [Major] Client-Owned `Freefall` State vs. Pod & Hazard Integrity
- **Files:** `docs/gdd/02-combat-math.md` (Hazards and pods), `docs/gdd/09-tech-architecture.md` (`CollectPod`).
- **Contradiction:** Instant client jumping (mobile feel) lets cheaters spoof `Humanoid` `Freefall` and `HumanoidRootPart.Y` to dodge all thorn waves/hanging thorns (`4 s` Spore each) and farm every aerial pod (`5–15` Gems per `15 m`) across rapid delve/Recall cycles.
- **Pattern:** **Beforehand Cushioning** + **Blessing in Disguise**. Use fixed constants (`JumpHeight = 7.2` studs, `WalkSpeed = 32`) on the server to bound `Freefall`: track `jumpStartUtc` and reject hazard immunity or `CollectPod` if continuous airborne time exceeds `1.2 s` (jump arc + `0.3 s` lag slack) or `CollectPod` repeats faster than `15 m / (8 m/s × 1.15) ≈ 1.6 s`.
- **Secondary Trade-off:** Rare false rejections if a client freezes > `1.2 s` mid-air.
- **IFR:** Client physics stays zero-latency while perpetual-`Freefall` spoofing yields zero extra Gems or hazard immunity.

### [Major] `PendingKeepLootBag` Hub Lock vs. Delayed Receipt Recovery
- **Files:** `docs/gdd/04-economy-progression.md` (Rebirth), `docs/gdd/09-tech-architecture.md` (Data), `design_draft.md` (#13).
- **Contradiction:** Locking players in the hub (`serverX ≤ 0`, no Rebirth) while `PendingKeepLootBag > 0` protects in-flight `ProcessReceipt` calls, but traps rejoining players or risks `Decline` (`×`) wiping `PendingKeepLootBag` before a disconnected Robux retry arrives.
- **Pattern:** **Segmentation**. Decouple prompt state from receipt state: copy `PendingKeepLootBag` into `PendingKeepLootSnapshot` when `PromptProductPurchase` opens; `Receipts` falls back to the snapshot if `PendingKeepLootBag == 0`.
- **Secondary Trade-off:** One extra saved field (`PendingKeepLootSnapshot`) and prompt-open tracking.
- **IFR:** Players can leave the hub immediately on decline without stranding retried Robux purchases.

---

## 2. Cross-File Contradictions, Missing Numbers & Builder Gaps

1. **[Major] `PendingKeepLootBag` lifecycle contradiction (`04` vs `09` vs `design_draft.md`):**
   - `09` (Data): while `PendingKeepLootBag > 0`, the player **cannot leave the hub or Rebirth**.
   - `04` (Rebirth): states Rebirth works only "with no Keep Loot bag pending," yet two sentences later says Rebirth "resets ... any unclaimed Keep Loot bag."
   - `design_draft.md` (#13): says it is "kept until decline, receipt, Rebirth or the next delve."
   - **Fix:** Adopt the segmented snapshot above, or remove "next delve" and "resets any unclaimed Keep Loot bag."
2. **[Major] Numbers absent from `tools/economy.json` (Locked Decision #7):**
   - `09` (Mega-Pod): `0.1 m` idle drop threshold (`< 0.1 m in 3 s`) and `0.5 m` delivery threshold (`x ≤ 0.5 m`).
   - `02` (Server checks): Slam downward velocity `60 studs/s`.
   - `09` (Camera): depth `24` studs and lead `6` studs.
   - **Fix:** Add `megapod.idle_min_m: 0.1`, `megapod.deliver_x_m: 0.5`, `slam_down_vel_studs: 60`, `camera: {depth_studs: 24, lead_studs: 6}`.
3. **[Minor] Unspecified LOD rule (`11` vs `09`/`12`):**
   - `11` (Risk 8) cites LOD limits "above 6 players nearby or 16.6 ms frames." `09` and `12` only specify `16.6 ms` and `lowGfx`; no `> 6 players` rule exists for a builder.
   - **Fix:** Drop "above 6 players nearby" from `11` or specify its exact behavior in `09`.
4. **[Minor] `zoneAt(i)` boundary mismatch (`02` vs `design_draft.md` #6):**
   - `02` uses `clamp(ceil(max(i, 1) / 100), 1, #zones)`; `design_draft.md` omits `max(i, 1)` (returns `0` for `i ≤ 0`).
   - **Fix:** Add `max(i, 1)` to `design_draft.md` #6.
5. **[Minor] Builder ambiguities (`06`/`08`/`09`):**
   - Opening Update Notes does not specify sending `UpdateSetting {key = "notesSeen", value = version}`.
   - `DailyShop` does not explicitly state resetting `DailyShop.bought = {}` when `DailyShop.dayIndex ~= today`.
