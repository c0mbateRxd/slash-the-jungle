# Round 19 Design Review (Mode: BRAINSTORM)

Checked `docs/gdd/00-master.md`–`13-toolchain.md`, `design_draft.md`, `tools/economy.json`, `tools/econ_sim.py`, and `docs/research/sim-v10-results.txt`. Economy numbers in `02`–`05` and `08` match `economy.json` and `sim-v10-results.txt`. Below are the remaining architectural gaps, contradictions, and unmade builder decisions.

## Findings

### 1. [Major] Other players' lead heroes and chat/banner cosmetics have no replication path
- **Where:** `docs/gdd/09-tech-architecture.md` (Networking, Performance), `04-economy-progression.md` (Rebirth), `06-ux-hud-offers.md` (Settings), `design_draft.md` (#12, #15, #22, #23).
- **What is wrong/missing:** `09` specifies 12 pooled lead-hero proxies in `Fx.luau`, `06` has `hideOtherHeroes`, and `04` specifies Rebirth 4 `[R4]` and VIP `TextChatService` tags plus a Rebirth 2 hub `BillboardGui` banner at `x = -8 m`. However, `InitState` and `State` are private to the owning player, and no remote or `Player` attribute replicates a player's lead `heroId`, `shiny`, `Rebirths`, or `VIP` status to other clients. In addition, 12 players' Rebirth 2 hub banners all target `x = -8 m` with no slot spacing or module owner in `design_draft.md`.
- **Concrete fix:**
  1. Replicate public visual state via `Player` attributes (`LeadHeroId`, `LeadHeroShiny`, `Rebirths`, `IsVip`) updated by `Economy`/`Summon` on join, `SetSquad`, `addHero`, `rebirth`, and pass purchase.
  2. Assign `TextChatService.OnIncomingMessage` tags to `Hud.luau` (`design_draft.md` #23) and the Rebirth 2 banner to `LaneView.luau` (#22), rendered either for the local player only or at 12 z-spaced offsets (`z = -12` to `-2` studs) so banners do not stack at `x = -8 m`.

### 2. [Major] Quick login-only sessions wipe out the next 8 h of Dojo income
- **Where:** `docs/gdd/04-economy-progression.md` (Offline Dojo), `09-tech-architecture.md` (Data), `design_draft.md` (#15 `Economy.luau`).
- **What is wrong:** `design_draft.md` #15 resets `LastSessionBanked` to `0` on join after paying `min(dojo8h, 0.5 × LastSessionBanked)`. The 8 h cap (`04`) is explicitly intended to bring players back ~3 times a day, but if a player logs in for 30 s to claim Dojo + daily login + free summon without delving, `LastSessionBanked` becomes `0` and their *next* 8 h offline payout is `0` coins.
- **Concrete fix:** Replace `LastSessionBanked` reset-on-join with a banked-credit pool `DojoBankPool` (added to on `onBank`, reset on Rebirth). On join, pay `paid = min(dojo8h, 0.5 * DojoBankPool)` and deduct `paid / 0.5` from `DojoBankPool` (floored at `0`). Total offline payout remains strictly capped at `0.5 ×` active banked coins (preventing infinite AFK farming) while letting a player claim across 2–3 short check-ins.

### 3. [Major] `saveAndWait` step (2) save ordering and `saveQueued` lifecycle are underspecified
- **Where:** `docs/gdd/09-tech-architecture.md` (Data — Receipts), `design_draft.md` (#12 `PlayerData.luau`).
- **What is wrong:** `09` step (2) states *"push the id into the cache and call `Profile:Save()`; if a save is already in flight... wait for it to finish and... call `Profile:Save()` once more"*. Calling `Profile:Save()` unconditionally before checking `inFlight` can trigger a redundant save, and `09` never specifies when `saveQueued` is cleared; if not cleared on `OnSave`/`OnAfterSave`, a later receipt in the same session will never trigger its follow-up save.
- **Concrete fix:** Specify exact control flow in `PlayerData.saveAndWait`: after granting and pushing `purchaseId`, if `not inFlight` call `Profile:Save()`; else wait for `OnAfterSave`, then if `purchaseId` is not in `LastSavedData` and `not saveQueued`, set `saveQueued = true`, call `Profile:Save()`, and clear `saveQueued = false` inside `OnSave` (when the save begins).

### 4. [Minor] `design_draft.md` vs `09-tech-architecture.md` contradictions and omissions
- **Where:** `design_draft.md` (#12, #13, #18), `09-tech-architecture.md` (Networking, Mega-Pod rules), `tools/economy.json`.
- **What is wrong:**
  1. `design_draft.md` #12 lists only `recall` as a one-shot `State` key; `09` specifies both `recall` and `outOfSpore`.
  2. `09` Mega-Pod rules say `Lane.setMegaPod(player, false)` clears the carrier flag, while `09` Teleports says Mega-Pod exit teleports to `x = -5 m, z = 0`; `design_draft.md` #13/#18 should state explicitly that `Lane.setMegaPod(player, false)` also performs the hub teleport and `PlaneConstraint` `z = 0` reset with the `≤ 2 s` arrival grace.
  3. `economy.json` names the Starter Pack hero key `starter_hero_id` (`"kaida_emberfang"`), which a builder could mistake for a free spawn hero (`04` starts with 0 heroes until 45 s). Rename to `starter_pack_hero_id` (update `SelfTest`).
