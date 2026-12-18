# Round 15 Implementation Readiness Review

Target audited: `docs/gdd/00-master.md`–`13-toolchain.md`, `design_draft.md`, `tools/economy.json`, `tools/econ_sim.py`, `docs/research/sim-v8-results.txt`, `docs/LESSONS.md`. Numbers in `00`, `04`, `05`, and `design_draft.md` match `economy.json` and `sim-v8-results.txt`.

## Findings

### 1. Major — `Autopilot.luau` jump math & hanging-thorn check break on `retreat`
- **Where**: `design_draft.md` (§21), `docs/gdd/01-core-loop.md` (Auto-Delve), `tools/economy.json` (`autopilot_jump_lead_s`: 0.35, `hazards`).
- **What is wrong**: `design_draft.md` §21 specifies jumping `0.35 s` before wave arrival, stopping `1.5 m` before a hanging thorn, and blocking jumps when a hanging thorn lies in `[x - 1 m, x + 4 m]`. Those signs assume walking right (`+8 m/s`, closing speed `20 m/s`). While `State.autoDelve == "retreat"` (walking left at `-8 m/s`), closing speed is `12 - 8 = 4 m/s`, the jump carries the player in `-x` (`[x - 4 m, x + 1 m]`), and stopping "before" a thorn is `thornX + 1.5 m`. Otherwise Autopilot misses the `0.3 s` window on retreat and triggers `autoForceOff` after 2 hits.
- **Concrete fix**: Set `v = 8` on `"on"` and `v = -8` on `"retreat"`; compute `t_hit = atUtc + (waveX - x) / (12 + v)`; block jumps for hanging thorns in `[x - 1, x + 4]` (`v > 0`) or `[x - 4, x + 1]` (`v < 0`); stop at `thornX - 1.5 * sign(v)`.

### 2. Major — `RedeemCode` has no failure feedback or `expiresUtc` zero-rule
- **Where**: `docs/gdd/09-tech-architecture.md` (Networking), `docs/gdd/08-liveops-events.md` (Event switching), `docs/gdd/06-ux-hud-offers.md` (More drawer).
- **What is wrong**: `RedeemCode {code}` is a `RemoteEvent`, and `State` only sends changed profile keys (`Gems`, `RedeemedCodes`) on success. A builder has no channel to show why a code failed (invalid, expired, already used). Also, `08` defines `codes = [{code, gems, expiresUtc}]` without stating whether `expiresUtc == 0` or `nil` means no expiry.
- **Concrete fix**: Change `RedeemCode` to a `RemoteFunction` (like `Summon`) returning `{ok: boolean, err?: "invalid" | "expired" | "redeemed" | "rate_limit"}`. Define `expiresUtc == nil or expiresUtc == 0` as never-expiring (otherwise require `now < expiresUtc`).

### 3. Major — `CutBatch` `index == 0` gap & `dash` backward-snap edge case
- **Where**: `docs/gdd/02-combat-math.md` (Ultimates, Server checks), `design_draft.md` (§13 `Lane.luau`).
- **What is wrong**:
  1. `02` checks `index < 0` (boss) and `index >= 1` (column), leaving `index == 0` unhandled.
  2. `02` says `dash` hits from the first living column at or ahead of `serverX - 2 m` and stops at `x = j - 1` of the first surviving column `j`. If `serverX = 1.5 m` and regrown column `1` (`x = 0..1`) survives, `j - 1 = 0`, which snaps `serverX` backward to `0 m` and triggers an unintended hub bank/exit.
- **Concrete fix**: Explicitly drop `index == 0` in `Lane.onCutBatch`. For `dash`, start at `max(1, floor(serverX) + 1)` (never behind `serverX`) and clamp the post-dash `serverX` to `>= prevServerX`.

### 4. Major — FTUE Step 5 Spore threshold ambiguity (50% vs 30%)
- **Where**: `docs/gdd/06-ux-hud-offers.md` (FTUE table), `docs/gdd/01-core-loop.md` (The 3-minute loop), `docs/gdd/07-audio.md`.
- **What is wrong**: `01` defines two Spore thresholds: yellow at `50%` and red (`recall.red_spore_frac`) at `30%`. `06` triggers FTUE step 5 on "first Spore warning | Spore bar pulses; one-line hint 'Walk back to bank!'" without specifying `50%` or `30%`.
- **Concrete fix**: Specify `50%` (yellow, matching the soft heartbeat in `07`) for FTUE step 5 in `06-ux-hud-offers.md`.

### 5. Minor — `LiveOps` poll interval contradiction across docs
- **Where**: `design_draft.md` (CUJ 6 vs §18), `docs/gdd/11-risks-alternatives.md` (lines 45, 121), `docs/gdd/08-liveops-events.md`, `tools/economy.json` (`liveops_poll_s`: 600).
- **What is wrong**: `economy.json`, `08`, and `design_draft.md` §18 use a `600 s` (10 min) poll + `0–120 s` jitter (written ≥ 15 min ahead), while `design_draft.md` CUJ 6 says "within 5 min if written later than 10 min before it" and `11` still cites a "5-min poll" and "≥ 10 min ahead".
- **Concrete fix**: Update `design_draft.md` CUJ 6 to "within 12 min if written later than 15 min before it" and align `11` to `10-min` poll / `15 min` ahead.

### 6. Minor — `HipHeight` formula & `MegaPod` `frontX` after column 60
- **Where**: `docs/gdd/09-tech-architecture.md` (Movement, Mega-Pod rules), `docs/gdd/08-liveops-events.md` (Blood Bloom).
- **What is wrong**:
  1. `09` sets `HipHeight` on `CharacterAdded` so `HumanoidRootPart` sits at `y = 3` (`standing_root_y_studs`), without giving the formula (`3 - rootPart.Size.Y * 0.5`, which is `2` for default R15).
  2. `09` does not specify `frontX = 60` in `Lane.setMegaPod` once all 60 Mega-Pod columns are broken so players can reach the pod at `60 m`.
  3. `08`/`09` do not state whether clients compute Blood Bloom's `:00`–`:05` UTC window locally (`GetServerTimeNow() % 3600 < 300` when `blood_bloom` is in `enabledFeatures`) or wait for a `State` push at `:00`/`:05`.
- **Concrete fix**: Specify `HipHeight = math.max(0, 3 - rootPart.Size.Y * 0.5)`, `frontX = 60` when `frontIndex > 60`, and client-side `GetServerTimeNow() % 3600 < 300` check when `blood_bloom` is enabled.
