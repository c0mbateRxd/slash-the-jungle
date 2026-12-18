# Round 12 Review — Codebase Details (`BRAINSTORM` / Technical Audit)

**Verdict:** Numbers in `tools/economy.json` and `docs/research/sim-v7-results.txt` match the GDD formulas, but 1 simulator-vs-FTUE blocker, 4 spec contradictions/missing interfaces, and 3 minor gaps would block a one-pass V1 build.

---

### 1. [Blocker] `econ_sim.py` grants day-1 login Gems and 2 free summons at `T = 0`, contradicting FTUE rules
* **Where:** `tools/econ_sim.py` (`sim()`, lines 122–124) vs `docs/gdd/06-ux-hud-offers.md` (Offers #1), `docs/gdd/04-economy-progression.md` (Currencies).
* **Wrong / Missing:** In `econ_sim.py`, `next_day = 0.0` triggers at `T = 0`, granting `300` login Gems and `2` free summons (`8` heroes) before the first delve. In the GDD, `FirstBankDone == false` blocks the join/login card (`loginReady = false`, `Claim {what = "login"}` rejected), and FTUE step 7 gives only `1` free summon after the first bank. Real session-1 players have `0` heroes until `45 s` (Ryo) and `300` fewer Gems than the simulator.
* **Fix:** In `econ_sim.py`, gate the first day's `login.day_gems` (`300`) and 1 of the 2 free summons until `banked_once` is true, rerun `python tools/econ_sim.py --test` and `python tools/econ_sim.py 30 10 > docs/research/sim-v7-results.txt`, and update `00-master.md` / `04-economy-progression.md`.

### 2. [Major] Auto-Delve `retreat -> off` on every bank breaks the repeat loop
* **Where:** `docs/gdd/01-core-loop.md` (Auto-Delve), `docs/gdd/09-tech-architecture.md` (`State`).
* **Contradiction:** `01` states "only the server moves `retreat` to off (on bank or out of Spore)", then immediately says it "banks and repeats", and later says only a 2-hit hazard retreat or out-of-Spore turns Auto off. Implementing the first sentence turns Auto-Delve off after every single run.
* **Fix:** Specify in `01` and `design_draft.md` #13: a normal bank during `autoDelve == "retreat"` transitions `retreat -> "on"` (repeat); only out-of-Spore, 2 hazard hits (`max_hazard_hits = 2`), Mega-Pod entry, or hub toggle sets `autoDelve = "off"`.

### 3. [Major] `SelfTest` key-parity check fails if `Zones.luau` holds Hub colours
* **Where:** `design_draft.md` #5, #20 vs `docs/gdd/12-art-style.md` (Palette by zone).
* **Contradiction:** `design_draft.md` #20 asserts `Economy.json` `zones` (`[1, 2]`) and `Zones.luau` have the *same keys*, while `12` says Hub hex values "go into `Config/Zones.luau`". Adding a `"hub"` or `0` key to `Zones.luau` fails `SelfTest` on day 1.
* **Fix:** Store Hub palette in `Zones.hub` (checked separately) or change `SelfTest` to assert `Economy.json.zones` indices (`1..#zones`) are a subset of `Zones.luau`.

### 4. [Major] Hardcoded numbers outside `tools/economy.json` (violates Locked Decision #7)
* **Where:** `docs/gdd/09-tech-architecture.md` (Networking, Mega-Pod rules), `02-combat-math.md` (Server checks), `08-liveops-events.md`, `tools/economy.json`.
* **Missing:** `economy.json` omits: Mega-Pod idle drop distance (`0.1 m` in `3 s`), Mega-Pod delivery threshold (`x <= 0.5 m`), remote rates (`State <= 10 Hz`, `LaneDelta <= 5 Hz`, `MegaPodState = 5 Hz`), `cut_reject` telemetry throttle (`10 s`), and `LiveOps` base poll (`300 s`).
* **Fix:** Add `megapod.idle_move_m: 0.1`, `megapod.deliver_x_m: 0.5`, `limits.state_hz: 10`, `limits.lane_delta_hz: 5`, `limits.megapod_state_hz: 5`, `limits.cut_reject_s: 10`, `liveops_poll_s: 300` to `economy.json`.

### 5. [Major] Missing module interfaces and key names a builder must decide
* **Where:** `design_draft.md` #3, #5, #13, #15, #20.
* **Missing:**
  1. `Economy.luau` (#15) pays `4 Gems/min` only if a cut was accepted or `serverX` moved `>= 1 m` in the last `60 s`, but `Lane.luau` (#13) defines no `getLastActiveUtc(player)` API. Add `getLastActiveUtc(player)` to `Lane.luau` (updated on accepted `CutBatch` or `|serverX - lastActiveX| >= 1`).
  2. `Lane.onOutOfSpore` omits its arguments; `Economy` needs `(player, depth, bag)` to evaluate the 3-run `10 m` Deep Lungs streak (`06`).
  3. If `FtueEpicGranted == true` and `FtueEpicRevealed == false` when a player rejoins, `Bootstrap` (#20) only wires `Summon` to `onBank`/`onHubReturn`—the reveal would never fire until the next bank. Check and fire `SummonResult` on join (after the join card closes).
  4. `Products.luau` (#5) uses `crystals_*`; specify the exact 5 keys (`crystals_300`, `crystals_900`, `crystals_2000`, `crystals_4500`, `crystals_10000`) so `Receipts` and `Telemetry` (`receipt.product`) match.

### 6. [Minor] Telemetry, `Parity.json`, and `loginReady` edge cases
* **Where:** `docs/gdd/10-launch-analytics.md`, `02-combat-math.md`, `06-ux-hud-offers.md`, `design_draft.md` #3.
* **Gaps:**
  1. `megapod_join` (`completed yes/no`) cannot be known at join; specify it fires at event end for all participants (`yes` on delivery, `no` on timeout) and on `PlayerRemoving` (`no`) if still active.
  2. `02` states `Parity.json` checks `zoneAt` at `d = 99, 100, 101`, but `design_draft.md` #3 omits `zoneAt` from `econ_sim.py --parity`. Add `zoneAt(100)=1, zoneAt(101)=2, zoneAt(102)=2`.
  3. Clarify in `06` that `loginReady` is evaluated only at join (staying `false` during session 1 even after `FirstBankDone` flips `true`, so the login card never pops up mid-session).
