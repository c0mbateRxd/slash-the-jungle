# Round 15 Review — Inventive Catalyst (Mode: BRAINSTORM)

## 1. [Major] Auto-Delve Movement vs. Hold-Recall Cancellation
- **Files & Sections:** `01-core-loop.md` (Recall, Auto-Delve); `09-tech-architecture.md` (Networking: `Recall`); `design_draft.md` (§21 `Autopilot.luau`)
- **Contradiction:** Continuous Autopilot movement (`8 m/s`) vs. Recall's standstill requirement (`serverX` moves ≤ `0.5 m` over `2.5 s`).
- **What is wrong:** `01` states Recall still works while Auto-Delve is on, and `09` specifies a completed Recall turns Auto-Delve off. However, `Autopilot.luau` drives `Humanoid:Move` every frame while `autoDelve` is `on` or `retreat`, and neither `01`, `09`, nor `design_draft.md` pauses `Autopilot` on `hold_start`. Holding Recall while Auto-Delve is active will immediately move `serverX > 0.5 m` and cancel the Recall.
- **Inventive Resolution (Inversion + Intermediary):** Invert control so `Input` notifies `Autopilot.setRecallHold(true)` on `hold_start`, zeroing `Humanoid:Move` for the `2.5 s` hold (and restoring movement on `hold_cancel` or server `recall = "cancelled"`).
- **Secondary Trade-offs:** Extra client-side state coupling between `Input` and `Autopilot`; if a player cancels a hold while `retreat` is active, `Autopilot` must resume left-walking immediately to avoid losing Spore.
- **IFR:** Manual Recall seamlessly overrides Autopilot without requiring the player to toggle Auto-Delve off first.

## 2. [Major] Server-Owned Hazard Timing vs. Mobile Latency on `lastAirborne`
- **Files & Sections:** `02-combat-math.md` (Hazards and pods); `tools/economy.json` (`hazards`)
- **Contradiction:** Server-authoritative thorn wave collision (`serverX` vs. wave `x`) vs. client-replicated jump state (`lastAirborne >= now - 0.3 s`).
- **What is wrong:** A Roblox jump (`JumpHeight = 7.2` studs at default gravity `196.2 studs/s²`) lasts `~0.54 s`. Because `serverX` lags client `HumanoidRootPart.Position.X` by network RTT + heartbeat clamping (`8 m/s × 1.15 × dt`), a wave moving at `12 m/s` can meet `serverX` slightly before or after the client visually jumps, eating into the `0.3 s` `thorn_jump_window_s` on 150–250 ms mobile connections. Additionally, `02` and `09` do not specify whether `Lane` captures `lastAirborne` via `Humanoid.StateChanged` or `Heartbeat` polling.
- **Inventive Resolution (Beforehand Cushioning + Preliminary Action):** Widen `thorn_jump_window_s` in `economy.json` from `0.3` to `0.45` s `[TUNE]` and specify `Humanoid.StateChanged` in `Lane` (recording `lastAirborne = now` on entering `Jumping` or `Freefall`, and updating while airborne).
- **Secondary Trade-offs:** Slightly more forgiving manual jumps (acceptable given `02` already treats hazard spoofing as low-stakes).
- **IFR:** Mobile players at 200 ms ping never take unfair phantom hits when jumping on visual cue.

## 3. [Major] Config-Only Saturday Heroes vs. Unspecified `hair` Asset Pipeline
- **Files & Sections:** `03-heroes-summons.md` (Look); `08-liveops-events.md` (Weekly update); `09-tech-architecture.md` (Folder layout); `12-art-style.md` (Direction); `design_draft.md` (§5 `Heroes.luau`)
- **Contradiction:** Config-only weekly hero releases (`C` rows) vs. unique Part-built hair/accessory geometry per hero.
- **What is wrong:** `08` marks weeks 1–3 hero additions as config-only (`C`), and `design_draft.md` gives each hero `{palette, hair}`, but no document defines what `hair` is (a Studio `Model` in `ReplicatedStorage.Assets`, a procedural Part list, or an asset ID). A builder must decide how `hair` is authored and loaded.
- **Inventive Resolution (Segmentation + Cheap Dispensables):** Pre-build 6–8 reusable Part-tuft `Hair` models in `ReplicatedStorage.Assets.Hair` (e.g., `"spiky"`, `"ponytail"`, `"hood"`, `"horns"`, `"bob"`, `"crown"`) during M3; `Heroes.luau` references `hair` by string key and `Fx.luau` tints it with `palette.accent`.
- **Secondary Trade-offs:** Saturday heroes share base hair silhouettes, mitigated by distinct 3-colour palettes and template VFX.
- **IFR:** Adding a Saturday hero requires only one table row in `Heroes.luau` and `0` new Studio models.

## 4. [Major] Single-Source Config vs. Unlisted Constants & Contradictions
- **Files & Sections:** `00-master.md` (Locked #7); `01-core-loop.md` (Auto-Delve); `03-heroes-summons.md` (Storage); `06-ux-hud-offers.md` (Settings); `09-tech-architecture.md` (`UpdateSetting`, Data); `tools/economy.json`
- **Contradictions & Missing Builder Decisions:**
  1. **`skipBelow` range contradiction:** `06` defines 5 rarities (`1`–`5`), while `09` (`UpdateSetting`) validates `skipBelow` as integer `1–6`. Fix: clamp `UpdateSetting` to `1–5` (the `skip_anim` pass already overrides `skipBelow`).
  2. **Hardcoded caps outside `economy.json`:** Hero storage cap (`100` in `03`), `PurchaseIdCache` cap (`50` in `09`), and zone length (`100` m in `02`) are absent from `economy.json`. Fix: add `hero_storage_max: 100`, `purchase_cache_max: 50`, and `zone_length_m: 100` to `economy.json` before M1.
  3. **Auto-Delve state machine:** `LESSONS.md` requires state machines as `from → event → to` tables, but `01` still describes Auto-Delve transitions in prose (leaving unclear whether a 2nd hazard hit during `retreat` sets `autoForceOff`). Fix: replace the prose with a 6-row transition table in `01`.

**Numbers check:** All milestones and pass effects in `00` and `04` match `docs/research/sim-v8-results.txt` and `tools/econ_sim.py`.
