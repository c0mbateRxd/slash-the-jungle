# Round 15 Review — Codebase Details & Telemetry

## 1. Blocker: Boss `CutBatch` rule omits `zone ≤ #zones` (nil index past zone 2)
- **Files:** `docs/gdd/02-combat-math.md` ("Server checks"), `design_draft.md` (§13 `Lane`)
- **What is wrong:** `02` accepts a boss entry (`−zone`) when `zone = ZoneCleared + 1`, `recentMaxX ≥ zone × 100 − 3 m`, and column `100 × zone` is dead. Because V1's lane continues endlessly past 200 m under zone 2 rules (`02` Bosses), a player with `ZoneCleared = 2` reaching `x ≥ 297 m` who sends `−3` passes the rule and calls `BossHP(3)` / `zones[3]` (nil in `Economy.json`, where `#zones = 2`).
- **Fix:** Add `and zone ≤ #Economy.zones` (`ZoneCleared < #zones`) to the `CutBatch` boss rule in `02` and `design_draft.md` §13, and add a `Lane` self-test rejecting `−3` when `ZoneCleared = 2`.

## 2. Major: Stale 5-min LiveOps poll in `design_draft.md` & `11-risks-alternatives.md`
- **Files:** `design_draft.md` (CUJ 6), `docs/gdd/11-risks-alternatives.md` (Round 12) vs `docs/gdd/08-liveops-events.md` ("Event switching") & `tools/economy.json`
- **What is wrong:** `08` and `economy.json` set `liveops_poll_s = 600` (10 min + 0–120 s jitter) and require events to be written `≥ 15 min` before `startUtc`. `design_draft.md` CUJ 6 still says `(or within 5 min if written later than 10 min before it)`, and `11` Round 12 says `≥ 10 min ahead, and the 5-min poll`.
- **Fix:** Update `design_draft.md` CUJ 6 to `(or within 10–12 min if written later than 15 min before it)` and `11` Round 12 to `≥ 15 min ahead` and `10-min poll (600 s)`.

## 3. Major: Unvalidated `ClientEvent` `offer_view` allows premature `StarterPack.shownUtc`
- **Files:** `docs/gdd/06-ux-hud-offers.md` ("Offers without pop-up spam"), `docs/gdd/09-tech-architecture.md` ("Networking"), `design_draft.md` (§15 `Economy`)
- **What is wrong:** `Economy` sets `StarterPack.shownUtc`, `LastLungsOfferUtc`, and the 120 s `offer_buy` attribution window when the client sends `ClientEvent {kind = "offer_view", value}`. Neither `09` nor `design_draft.md` specifies server-side state validation on `offer_view`: a modified client can send `offer_view = "starter"` at second 0 to start/expire the 24 h Starter Pack before killing boss 1, or send `offer_view = "crystals"` while restricted.
- **Fix:** Specify in `09` and `design_draft.md` §15 that `Economy` accepts `offer_view` for `starter`/`lungs` only when present in the player's pending `offers` list, `keep_loot` only when `PendingKeepLootBag > 0`, `coins2x` only when `not Passes.coins2x`, and `crystals` only when not `ArePaidRandomItemsRestricted`.

## 4. Major: 3 AM observability gaps (`warn()` unverified, `Profile:Save()` & schema kicks)
- **Files:** `docs/gdd/10-launch-analytics.md` ("Telemetry"), `docs/gdd/09-tech-architecture.md` ("Data")
- **What is wrong:** `10` marks `warn()` visibility in Creator Dashboard error reports as `UNVERIFIED`. Until verified, single `liveops_fetch_fail` polls, malformed `events` entries, `api_fail` (`gamepass`), and non-receipt `Profile:Save()` failures rely only on `warn()` and have no guaranteed production error log. `schema_mismatch_kick` also lacks a `task.spawn(error, msg)` call.
- **Fix:** Verify `warn()` in M1. Add `service = "datastore"` to `api_fail` (keeps 3 custom fields) for non-receipt `Profile:Save()` failures, and call `task.spawn(error, msg)` on `schema_mismatch_kick` and malformed `LiveOps/Schedule` entries (once per bad `eventId` per poll).

## 5. Minor: Contradictions in `design_draft.md` (CUJ 3 Crystal pack & §18 `MegaPod`)
- **Files:** `design_draft.md` (CUJ 3, §18) vs `docs/gdd/05-monetization.md`, `docs/gdd/09-tech-architecture.md`
- **What is wrong:** (a) CUJ 3 says `buys 500 Crystals`, which does not exist as a Crystal pack (`05`: `300 / 900 / 2,000 / 4,500 / 10,000`; 500 is only inside `starter`). (b) §18 says `` `cut`/`carry` validated as in GDD 09 ``, but `MegaPodAction` only has `action = "cut"` (carrier is server-assigned by distance).
- **Fix:** Change CUJ 3 to `300 Crystals` and remove `/carry` from §18.

## 6. Minor: `09` Mega-Pod rules omit `backward_drop_m` and `grief_regrab_s`
- **Files:** `docs/gdd/09-tech-architecture.md` ("Mega-Pod rules") vs `docs/gdd/01-core-loop.md` & `tools/economy.json`
- **What is wrong:** `09` lists the 3 s idle (`< 0.1 m`) and 5 s progress (`< 2 m`) drop rules and 1 s re-grab cooldown, but omits `backward_drop_m` (1.5 m away from hub) and `grief_regrab_s` (5 s cooldown after idle/no-progress/backward drops) defined in `01` and `economy.json`.
- **Fix:** Add `backward_drop_m` (1.5 m) and `grief_regrab_s` (5 s) to `09` Mega-Pod rules.

## 7. Minor: `skipBelow` range mismatch (`1–6` vs `1–5`) & playtime Gems tick ambiguity
- **Files:** `docs/gdd/09-tech-architecture.md` (`UpdateSetting`), `docs/gdd/06-ux-hud-offers.md` ("Settings"), `docs/gdd/04-economy-progression.md` ("Currencies")
- **What is wrong:** `09` validates `skipBelow` as integer `1–6`, while `06` defines rarity IDs `1–5` and states the Skip pass ignores `skipBelow`. Also, `04` ("paid per 60 s of active time") vs `01` ("in the last 60 s") leaves a builder to decide whether the 60 s `playtime_gems_tick_s` timer pauses or resets when inactive.
- **Fix:** Clamp `skipBelow` to `1–5` in `09` (or document `6 = skip all` in `06`), and specify in `04` that `Economy` ticks every 60 s of `autoDelve == "off"` time, paying 4 Gems (5 with VIP) if `now - Lane.getLastActiveUtc(player) <= 60`.
