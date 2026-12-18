# Round 18 Structural Review

## Findings

### 1. [Blocker] `LiveOps.luau` build-order and M4/M5 split contradiction
- **Files & sections:** `docs/gdd/00-master.md` (Launch scope), `docs/gdd/09-tech-architecture.md` (Folder layout, Networking), `design_draft.md` (Target Files #5, #18, #20).
- **What is wrong:** `00-master.md` defers M5 (`LiveOps/Schedule` reader, Mega-Pod, Auto-Delve, Blood Bloom, darkness, daily shop) until after the V0.9 soft-launch gate (M1–M4). However, `09-tech-architecture.md` places `LiveOps.luau` at server load order 3 (before `Lane`, `Summon`, `Economy`, `Receipts`), and M3/M4 features require it before M5: `Receipts` (M4) sells the 199 R$ Server Luck product via `LiveOps.grantServerLuck(900)`, `Summon` (M3) reads `LiveOps.current()` and `serverLuckUntil`, and `Economy` (M4) redeems codes from `Events.luau` defaults (`00-master.md` Launch scope). Additionally, `Events.luau` in `09-tech-architecture.md` and `design_draft.md` #5 lacks a `codes` table, so V0.9 code redemption has no data source.
- **Concrete fix:** Create a minimal `LiveOps.luau` in M3 (load order 3) that reads `Events.luau` defaults (adding `codes = {}` to `Events.luau`), owns `serverLuckUntil` + `grantServerLuck(seconds)` (with `max_remaining_s = 3600`), and returns `isEnabled(_) = false`. In M5, add the `LiveOps/Schedule` DataStore poller (600 s + 0–120 s jitter) and `onScheduleChanged` without changing module dependencies.

### 2. [Major] Restricted-market Starter Pack grant contradicts across 4 files
- **Files & sections:** `docs/gdd/05-monetization.md` (Developer products, lines 30 & 37), `docs/gdd/03-heroes-summons.md` (Two currencies), `design_draft.md` (CUJ 4, Target Files #5), `conductor/tracks/m4.md` (Scope).
- **What is wrong:** `05-monetization.md` line 37 states restricted players receive "only its hero and coins" (with no coin amount defined anywhere in `economy.json` or `Products.luau`), whereas `05-monetization.md` line 30, `03-heroes-summons.md`, and `design_draft.md` specify **hero only** (`kaida_emberfang`, no Crystals, no Gems, no coins), and `conductor/tracks/m4.md` states "Gems starter pack".
- **Concrete fix:** Change `05-monetization.md` line 37 from "only its hero and coins" to "only its hero", and change `conductor/tracks/m4.md` from "Gems starter pack" to "hero-only starter pack".

### 3. [Major] Client vine pool size mismatch (`40` vs `60` parts)
- **Files & sections:** `conductor/tracks/m1.md` (Scope), `docs/gdd/09-tech-architecture.md` (Folder layout, Performance), `design_draft.md` (Target Files #22), `tools/economy.json` (`lane_view.window_m`).
- **What is wrong:** `economy.json` (`window_m = 40`), `09-tech-architecture.md`, and `design_draft.md` specify a 40-part vine pool (1 part per 1 m column over 40 m), while `conductor/tracks/m1.md` specifies `60 parts`.
- **Concrete fix:** Update `conductor/tracks/m1.md` Scope to `client vine pool (40 parts)` to match `economy.json` (`window_m = 40`).

### 4. [Minor] `PlayerRemoving` cleanup omits `Combat` and `Summon` per-player tables
- **Files & sections:** `docs/gdd/09-tech-architecture.md` (Networking, reverse-order `PlayerRemoving` cleanup), `design_draft.md` (Target Files #14, #16).
- **What is wrong:** `09-tech-architecture.md` specifies `PlayerRemoving` cleanup for `MegaPod`, `Lane`, `Economy`, and `PlayerData`, but omits `Combat` (which tracks per-player `slam` 1 s cooldown timestamps) and any session state in `Summon`, leaving unbounded per-player tables in long-lived servers.
- **Concrete fix:** Add `Combat.clearPlayer(player)` (and `Summon.clearPlayer(player)` if it caches rate-limit timestamps) to the reverse-order `PlayerRemoving` chain in `Bootstrap.server.luau` before `PlayerData`.

### 5. [Minor] `ClientEvent` `hint` values and `OfferRules` collapse counter left implicit
- **Files & sections:** `docs/gdd/09-tech-architecture.md` (Networking, `ClientEvent`), `docs/gdd/06-ux-hud-offers.md` (Screen layout, Offers rule 3), `design_draft.md` (Target Files #8b).
- **What is wrong:**
  1. `09-tech-architecture.md` defines `ClientEvent {kind = "ftue" | "offer_view" | "hint", value}` with explicit allowed values for `ftue` (`1, 3, 5`) and `offer_view`, but does not list the allowed `value` strings for `hint` in the Networking table (only implied by `DataSchema`'s `Hints {jump, skill, boss}`).
  2. `06-ux-hud-offers.md` states the auto-opening Upgrades panel "stays collapsed for the session if the player collapses it twice", but `OfferRules` `ctx` (`{inLane, cardOpen, banksNoAfford, coins2xShown, ownedPasses}`) has no collapse counter; a builder must decide where that state lives.
- **Concrete fix:** In `09-tech-architecture.md`, state `hint` values are `"jump" | "skill" | "boss"`. In `06-ux-hud-offers.md` and `design_draft.md` #23, explicitly assign `upgradesCollapseCount` (max 2) to `Hud` state (not `OfferRules`).

### 6. [Minor] Join card "Collect" behaviour when `loginReady == false`
- **Files & sections:** `docs/gdd/06-ux-hud-offers.md` (Offers rule 1), `docs/gdd/09-tech-architecture.md` (Networking `Claim` and `InitState`).
- **What is wrong:** When a player rejoins with `dojoJoin.coins > 0` and `loginReady == false`, the join card still appears with one "Collect" button, but `Claim {what = "login"}` is rejected when `loginReady` is false.
- **Concrete fix:** Specify in `06-ux-hud-offers.md` / `design_draft.md` #23 that tapping "Collect" on the join card sends `Claim {what = "login"}` only when `loginReady` is true, and otherwise closes the card locally (since Dojo coins were already credited on join).
