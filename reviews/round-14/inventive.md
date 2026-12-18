# Round 14 Review — Inventive Catalyst (BRAINSTORM)

## 1. Fixed Teleport Grace vs. Mobile RTT (Major)
- **Files/Sections**: `docs/gdd/02-combat-math.md` (§ Server checks), `docs/gdd/09-tech-architecture.md` (§ Mega-Pod rules), `tools/economy.json` (`units.teleport_grace_s`).
- **Contradiction**: Keeping `teleport_grace_s` short (`0.5 s`) avoids blocking legitimate movement after a hub/Mega-Pod teleport, but any mobile RTT or physics-ownership handoff slower than `0.5 s` delivers the stale pre-teleport `HumanoidRootPart.Position.X` (`> 0`) after the grace expires, pulling `serverX` back into the lane at `8 × 1.15 m/s`.
- **Inventive Resolution (Inversion + Beforehand Cushioning)**: Replace the blind `0.5 s` timer with a convergence gate: ignore reported `x > 0` (or `x ≤ 0` on Mega-Pod entry) until the server observes `|HumanoidRootPart.Position.X - targetX| <= 2 m`, bounded by a `2.0 s` safety ceiling.
- **Secondary Trade-off**: A client that stalls on teleport stays ignored up to `2.0 s` instead of `0.5 s` (benign since `serverX` is already at the target).
- **IFR**: Teleports self-confirm on arrival without tuning a brittle latency guess.

## 2. Mega-Pod Solo Margin & Carrier Griefing (Major)
- **Files/Sections**: `docs/gdd/01-core-loop.md` (§ Server event: Mega-Pod), `docs/gdd/09-tech-architecture.md` (§ Mega-Pod rules), `tools/economy.json` (`megapod`).
- **Contradiction**: Lowering `hits_per_column` to `2` lets small groups finish inside `90 s` without lengthening the event (round 7), yet `60 × 2 = 120` hits at `2 swings/s` (`60 s`) + `60 m / 8 m/s` (`7.5 s`) + `59.5 m / 5.6 m/s` carry (`10.625 s`) = `78.125 s`, leaving only `11.875 s`. A player delving at `100 m` needs `12.5 s` + `1.25 s` (`13.75 s`) just to reach the portal at `x = -10 m`, making a solo finish mathematically impossible (`91.9 s > 90 s`). Separately, the carrier check (`< 2 m` progress in `5 s`) lets a griefer walk *away* from the hub or stall `4.9 s`, drop, and re-grab after `1 s` (`regrab_cooldown_s`).
- **Inventive Resolution (Dynamics + Blessing in Disguise)**:
  1. Set `hits_per_column` minimum to `1` when `playersInLane <= 1` (saving `30 s`, total `48.1 s`), keeping `[2, 6]` for `>= 2` players.
  2. Drop the pod immediately if `podX > minPodX + 1.5 m` (backward movement) and apply a `5 s` re-grab cooldown to any player who triggers a drop (idle, no progress, or backward), instead of `1 s`.
- **Secondary Trade-off**: Solo Mega-Pods finish faster (`~48 s`); an accidental `0.3 s` right-tap by a carrier drops the pod.
- **IFR**: Small servers stay winnable for active delvers, and griefing self-evicts the carrier.

## 3. One-Shot Vine Collision Stutter at 5 Hz (Major)
- **Files/Sections**: `docs/gdd/01-core-loop.md` (§ The 3-minute loop), `docs/gdd/02-combat-math.md` (§ Server checks), `docs/gdd/09-tech-architecture.md` (§ Networking), `design_draft.md` (§ 22 `LaneView`).
- **Contradiction**: `LaneDelta` is capped at `≤ 5 Hz` (`200 ms` + RTT) while the player walks at `8 m/s` (`1.6–2.4 m` per update) and swings up to `4/s` (`SpeedLevel = 20`). If `LaneView` waits for `LaneDelta` to disable vine collision, one-shotting players hit an invisible wall every column; if it disables collision without prediction bounds, lag spikes desync `HumanoidRootPart` ahead of `serverX`.
- **Inventive Resolution (Preliminary Action)**: Have `LaneView` predict column HP locally using `Formulas.swingDamage` and `Formulas.cutWidth` to disable collision immediately on predicted kill, while `LaneDelta` reconciles mismatches (crits or dropped tokens).
- **Secondary Trade-off**: `LaneView` mirrors a small `hp` table for the `40 m` window.
- **IFR**: Movement feels zero-latency while damage and coins stay 100% server-owned.

## 4. Autopilot Hanging-Thorn Deadlock (Minor)
- **Files/Sections**: `docs/gdd/01-core-loop.md` (§ Auto-Delve), `design_draft.md` (§ 21 `Autopilot.luau`).
- **Contradiction**: `Autopilot` refuses to jump within `[hangingX - 1 m, hangingX + 4 m]` (`5 m` of every `18 m` = `28%` of Zone 2) to avoid hanging thorns, so it eats unavoidable thorn waves (`4 s` Spore) and after `2` hits (`max_hazard_hits`) the server forces Auto-Delve off.
- **Inventive Resolution (Preliminary Action)**: If a warned wave's predicted arrival lands inside `[hangingX - 1 m, hangingX + 4 m]`, `Autopilot` pauses at `hangingX - 1.5 m` until the wave passes, or `Lane` excludes waves blocked by a hanging thorn from `hazardHits`.
- **Secondary Trade-off**: Brief pauses slightly trim Zone 2 Auto-Delve coin rate.
- **IFR**: Auto-Delve only halts on genuine failures, not geometry overlap.

## 5. Unspecified Builder Decision: Visual Character Desync (Minor)
- **Files/Sections**: `docs/gdd/02-combat-math.md` (§ Server checks).
- **Gap**: `Lane` clamps `serverX`, but never specifies when/whether to teleport `HumanoidRootPart` back if a client's character drifts far ahead of `serverX` (e.g., missed collision during packet loss). Fix: snap character `CFrame.X` to `serverX` if `|hrpX - serverX| > 6 m` outside `teleport_grace` / `dash_grace`.
