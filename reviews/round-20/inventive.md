# Round 20 Review — Inventive Catalyst (Mode: BRAINSTORM)

## GrassChopper-Edge Guardrails (`00-master.md`)
All 8 guardrails verified across `01`–`13`, `economy.json`, and `sim-v10-results.txt`. **0 Blockers** (no risk removal, no depth flattening, no sold skips, no AFK/clicker drift).

---

## Findings

### 1. Major — Client Collision Prediction vs. Server Crit & `serverX` Clamp
- **Scope:** `02-combat-math.md` (§Server checks), `design_draft.md` (#13 `Lane.luau`, #22 `LaneView.luau`)
- **Dimension:** Contradiction Elimination & Inventive Transforms
- **Contradiction:** Client responsiveness (instant collision drop via `Formulas` prediction) versus Server combat authority (server-only `Crit` 5% ×2 roll and `serverX` clamp ≤ 2 m past the first living column, with a 6 m drift snap-back). On a server crit, the client keeps a dead vine solid for up to 200 ms (`LaneDelta` at 5 Hz); on a dropped/lagged batch, the client drops collision early and risks a jarring 6 m snap-back.
- **Inventive Resolution Pattern:** **Beforehand Cushioning + Dynamics**. Keep `Crit` server-only, but when client-predicted HP on the front column falls to `≤ 1` non-crit swing, drop its collision optimistically (`Beforehand Cushioning`) and replace the hard `drift_snap_m = 6` teleport with a soft velocity/CFrame pull (`Dynamics`) when `|HRP.X - serverX| > 2 m` only if `LaneDelta` confirms the column is still alive.
- **Secondary Operational Trade-offs:** High-ping players (>200 ms) may step 1–2 m into a surviving column before `LaneDelta` corrects it.
- **Ideal Final Result (IFR):** Zero invisible-wall stalls on crits and zero abrupt 6 m snaps on mobile lag, with no extra remote traffic.

### 2. Major — Single-Key `LiveOps/Schedule` Polling vs. Scale & Kill-Switch Latency
- **Scope:** `08-liveops-events.md` (§Event switching), `design_draft.md` (#18 `LiveOps.luau`)
- **Dimension:** Contradiction Elimination & Inventive Transforms
- **Contradiction:** Simplicity of one `< 2 KB` DataStore key polled every `600 s + 0..120 s` versus global DataStore read load (`25 MB/min` per-key limit, `UNVERIFIED` above 10K CCU) and a 12-minute blind window for emergency feature kill-switches.
- **Inventive Resolution Pattern:** **Intermediary + Beforehand Cushioning**. Insert a `MemoryStoreService` TTL cache (`LiveOpsCache`, `600 s` TTL) as an **Intermediary** in M5: servers read `MemoryStore` first and only read DataStore `LiveOps/Schedule` on cache miss (populating the cache), falling back to direct `pcall` DataStore reads (`Beforehand Cushioning`) if `MemoryStore` throttles.
- **Secondary Operational Trade-offs:** Adds `MemoryStoreService` quota monitoring in M5 and a two-tier read path.
- **Ideal Final Result (IFR):** DataStore per-key reads drop from `O(servers / 10 min)` to `1 read per 10 min` globally regardless of CCU.

### 3. Major — Monolithic `Lane.luau` ("One Writer") vs. M5 Feature Isolation
- **Scope:** `09-tech-architecture.md` (§Networking), `design_draft.md` (#13 `Lane.luau`)
- **Dimension:** Contradiction Elimination & Inventive Transforms
- **Contradiction:** Keeping `Lane.luau` as the sole writer of `serverX` (round-12 decision) versus isolating M5 (`MegaPod` and `Auto-Delve`) from M1–M4 core delve physics. Currently `Lane.luau` branches on `inMegaPod` across `Heartbeat`, `CharacterAdded`, teleports, and clamps, coupling M5 changes directly into core delve code.
- **Inventive Resolution Pattern:** **Extraction / Taking Out** (preserving one `serverX` writer). Extract lane bounds and clamp rules into a data-driven `laneProfile` table (`{minX, maxX, speedLimit, frontX, zPlane, onExit}`) swapped by `setMegaPod`, so `Lane.Heartbeat` runs one uniform clamp loop without `inMegaPod` branches.
- **Secondary Operational Trade-offs:** Minor indirection in `Lane.Heartbeat`; `MegaPod` must update `frontX` via `setMegaPod` (already specified).
- **Ideal Final Result (IFR):** `Lane.luau` contains zero `inMegaPod` special-case branches in movement/clamp logic.

### 4. Major — Restricted-Market Policy Contradiction (`VIP` Luck & Late Receipts)
- **Scope:** `03-heroes-summons.md` (§Luck, §Two currencies), `09-tech-architecture.md` (§Data/Receipts), `design_draft.md` (#7, #17)
- **What is wrong:** `03` and `05` state that for `ArePaidRandomItemsRestricted` players, VIP grants `+25%` coins instead of luck (`1.2×`) and Gems. However, `03` (`FinalLuck`) and `design_draft.md` #7 (`SummonOdds.finalLuck`) apply `VIP(1.2)` without checking `isRestricted`. Additionally, `09` (`Receipts.luau`) only gates `StarterPack` on `isRestricted`; a delayed `ProcessReceipt` retry for `crystals_*`, `scrolls_*`, or `luck*` arriving after a player enters a restricted region has no defined rule.
- **Concrete fix:** Pass `vip = ownsVip and not PlayerData.isRestricted(player)` into `SummonOdds.finalLuck`, and specify in `09` that `Receipts` grants non-Starter paid-randomness receipts only if `not isRestricted` (or converts/refunds—cannot return `NotProcessedYet` forever; document the exact policy choice).

### 5. Minor — Soft-Launch Stub Visibility for `MegaPod` Portal
- **Scope:** `00-master.md` (§Launch scope), `01-core-loop.md`, `09-tech-architecture.md` (§Soft-launch stubs)
- **What is missing:** `09` states the Mega-Pod portal is hidden until M5 and `MegaPod.getState()` returns `{active = false, nextAtUtc = 0}`, while `01` places the portal part at `x = −10 m`. A builder needs the explicit client rule: `LaneView`/`Hud` hides/disables the portal part whenever `not active and nextAtUtc == 0`.
