# Round 16 Review — Codebase Details

## Findings

1. **Major — `api_fail` `service = "datastore"` fails `Telemetry` assertion**
   - **Files:** `docs/gdd/09-tech-architecture.md` (§ Data), `docs/gdd/10-launch-analytics.md` (§ Telemetry), `design_draft.md` (§ 19 `Telemetry.luau`).
   - **Problem:** `09` states every failed DataStore save logs `api_fail` with `service = "datastore"`. However, `10` restricts `api_fail.service` to `policy / gamepass`, and `design_draft.md` specifies that `Telemetry.luau` asserts only the field values listed in `10`. Logging a failed save will throw an assertion error.
   - **Fix:** Add `datastore` to `api_fail.service` allowed values in `10-launch-analytics.md` (`policy / gamepass / datastore`).

2. **Major — No client signal for empty-bag Out-of-Spore**
   - **Files:** `docs/gdd/01-core-loop.md` (§ The 3-minute loop), `docs/gdd/09-tech-architecture.md` (§ Networking, § Data).
   - **Problem:** `01` says on Out-of-Spore with an empty bag, "the screen shows no offer and the player returns to the hub." `09` only sets `PendingKeepLootBag` when `bag > 0`, and `State` has no `outOfSpore` one-shot key (only `recall`). When `bag == 0`, `PendingKeepLootBag` stays `0`, so `State` sends no change and the client cannot distinguish an empty-bag Out-of-Spore from a normal teleport/bank.
   - **Fix:** Either add a one-shot `outOfSpore = true` key to `State` (flushed like `recall`) when `bag == 0`, or state in `01-core-loop.md` that `bag == 0` shows no out-of-Spore screen and only teleports to `x = -5 m`.

3. **Major — `MegaPod` cuts cannot update `Lane.lastActiveUtc`**
   - **Files:** `docs/gdd/01-core-loop.md` (§ Auto-Delve), `docs/gdd/09-tech-architecture.md` (§ Networking), `design_draft.md` (§ 13 `Lane.luau`, § 18 `MegaPod.luau`).
   - **Problem:** `01` requires Mega-Pod cuts to count toward the 60 s active window for playtime Gems (`Lane.getLastActiveUtc`). `09` and `design_draft.md` list the `Lane` methods callable by `MegaPod` (`consumeSwingToken`, `setMegaPod`, `setCarrier`, `getServerX`), none of which mark a validated Mega-Pod cut as active time (updating inside `consumeSwingToken` would count rejected swings).
   - **Fix:** Add `Lane.markActive(player)` to `09` and `design_draft.md` (§ 13, § 18), called by `MegaPod` only after a `cut` passes validation.

4. **Minor — `Autopilot` hanging-thorn window not mirrored in retreat**
   - **Files:** `design_draft.md` (§ 21 `Autopilot.luau`).
   - **Problem:** § 21 says every window is mirrored on `retreat` (`velocity = -8 m/s`), but then hardcodes "never when a hanging thorn lies within `[x - 1 m, x + 4 m]`", which is forward-only and would jump into thorns behind the player while retreating.
   - **Fix:** Specify `[x - 1 m, x + 4 m]` for `autoDelve == "on"` and `[x - 4 m, x + 1 m]` for `autoDelve == "retreat"`.

5. **Minor — `bossHp` initialization and `leave_m` reset timing unspecified**
   - **Files:** `docs/gdd/02-combat-math.md` (§ Bosses), `design_draft.md` (§ 13 `Lane.luau`).
   - **Problem:** `02` says Boss HP resets when `serverX` is more than `10 m` before the boss (`serverX < zone * 100 - 10`), and `weakStartUtc` resets to `0` with it. Neither `02` nor `design_draft.md` specifies whether `bossHp` initializes when entering the zone or lazily on the first hit, nor that `Heartbeat` only triggers the `leave_m` reset while `bossHp > 0`.
   - **Fix:** State in `design_draft.md` (§ 13) that `bossHp` initializes lazily on the first hit (`BossHP(zone)`), and `Heartbeat` resets `bossHp = 0`, `weakStartUtc = 0`, `lastWeakWindow = 0` when `bossHp > 0` and `serverX < zone * 100 - 10`.

6. **Minor — Hero chibi rig `HipHeight` vs Humanoid-less `Motor6D` models**
   - **Files:** `docs/gdd/12-art-style.md` (§ Direction), `design_draft.md` (§ 22 `Fx.luau`).
   - **Problem:** `12` specifies hero chibis with `Motor6D` limbs and "lowered `HipHeight`", which is a `Humanoid` property. Creating `Humanoid`s for squad and 12 proxy heroes hurts mobile performance, and `Fx.luau` does not state whether heroes have `Humanoid`s.
   - **Fix:** Clarify in `12` and `design_draft.md` (§ 22) that hero models have no `Humanoid` (animated via `Motor6D` CFrames) and are placed at ground `y` directly.

7. **Minor — `economy.json` `_doc_hits` omits `solo_hits`**
   - **Files:** `tools/economy.json` (`megapod._doc_hits`), `docs/gdd/01-core-loop.md` (§ Server event: Mega-Pod).
   - **Problem:** `_doc_hits` says `clamp(players, 2, 6)`, omitting `solo_hits: 1` when `players == 1`.
   - **Fix:** Update `_doc_hits` to note `1 when players == 1, else clamp(players, 2, 6)`.

## Numbers & Open Builder Decisions
- **Numbers check:** All milestones, pass effects, and Dojo offline share (`0.21` median, `0.60` p90) in `00-master.md`, `04-economy-progression.md`, and `design_draft.md` match `docs/research/sim-v8-results.txt` and `tools/economy.json`. `Formulas.luau` `columnHp(100 * zone + 1)` and `columnCoins(bestDepth + 1)` match `econ_sim.py`'s 0-based `hp(100 * zone)` and `coin(best)`.
- **Builder must still resolve (tagged UNVERIFIED):** ProfileStore 1.0.3 `OnSave`/`OnAfterSave` signatures in M1 (`09`); whether `warn()` appears in Creator Dashboard error reports in M1 (`10`); 25 MB/min `LiveOps/Schedule` key read limit in M5 (`08`).
