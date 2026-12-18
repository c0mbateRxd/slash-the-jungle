# Implementation Readiness Review — Round 19 (BRAINSTORM)

Lens: `implementation_readiness` (Pragmatic Tech Lead). Checked `docs/gdd/00-master.md`–`13-toolchain.md`, `design_draft.md`, `tools/economy.json`, `tools/econ_sim.py`, `docs/research/sim-v10-results.txt`, and `docs/LESSONS.md`. No blockers remain; 4 major and 3 minor readiness gaps found.

## Findings

### 1. [Major] `SetSquad` lacks duplicate-UID validation
- **Files & sections:** `09-tech-architecture.md` (Networking: `SetSquad`), `design_draft.md` (#15 `Economy.luau`).
- **Issue:** `SetSquad` validates only `uids owned, ≤ squad size (3, or 4 with the pass)`. Without a uniqueness check, a modified client sending `{uid1, uid1, uid1}` stacks the same hero's `HeroBonus` 3× (or 4×) in `Formulas.swingDamage`.
- **Concrete fix:** In `Economy.setSquad`, reject the request if any `uid` appears more than once in `uids` (track with a `seen` set).

### 2. [Major] `Spore` is not synced when `Lungs` upgrades or `Rebirth` resets it
- **Files & sections:** `01-core-loop.md` (The 3-minute loop), `04-economy-progression.md` (Rebirth), `09-tech-architecture.md` (Networking), `design_draft.md` (#13 `Lane.luau`, #15 `Economy.luau`).
- **Issue:** `01` states Spore "refills instantly in the hub", but neither `09` nor `design_draft.md` specifies updating `Lane`'s `spore` when `Upgrades.lungs` is bought or reset to `0` on Rebirth. On Rebirth, `spore` stays at the previous life's higher cap (e.g., > 100 s instead of `25 s` × `DeepLungs`), and buying `Lungs` in the hub leaves `spore` below the new cap until the next delve return.
- **Concrete fix:** In `Lane`'s `Heartbeat` whenever `serverX <= 0` and not `inMegaPod` (or via `Lane.syncSpore(player)` called by `Economy.buyUpgrade` and `Economy.rebirth`), set `spore = Formulas.sporeCap(lungs, deepLungsMult)` and push `spore` to `State` if changed.

### 3. [Major] Placeholder `0` IDs in `Products.luau` will trigger `api_fail` during M1–M4 testing
- **Files & sections:** `09-tech-architecture.md` (Data: Join), `design_draft.md` (#5 `Products.luau`).
- **Issue:** `design_draft.md` #5 notes pass/product IDs are "filled after creating them in the Creator Dashboard". Until real IDs are pasted, `MarketplaceService:UserOwnsGamePassAsync(userId, 0)` on join will error for all 6 passes, logging `api_fail` and `warn()` lines on every M1–M4 Studio playtest.
- **Concrete fix:** In `PlayerData.start`, skip `UserOwnsGamePassAsync` when `pass.id <= 0` (keeping the cached `Passes` value); in `Hud`/`Shop`, disable purchase prompts when `id <= 0`.

### 4. [Major] Thorn-wave spawn rule during retreat below 40 m is unspecified
- **Files & sections:** `02-combat-math.md` (Hazards and pods), `design_draft.md` (#13 `Lane.luau`).
- **Issue:** `02` states "Thorn wave (from 40 m)" and "spawns 15 m ahead of `serverX`", without stating whether the `40 m` check (`hazards.thorn_start_m`) gates spawning when `serverX < 40 m` during a retreat, or only unlocks waves for the rest of the delve. A builder must guess.
- **Concrete fix:** Specify in `02` and `Lane`: the server starts a `Hazard` warning only while `serverX >= hazards.thorn_start_m` (40 m) and not within `boss.thorn_pause_m` (3 m) of a living boss; already-spawned waves continue moving until `x <= 0`.

### 5. [Minor] `AutoDelveUnlocked` behaviour during V0.9 soft launch
- **Files & sections:** `00-master.md` (Launch scope), `09-tech-architecture.md` (Soft-launch stubs).
- **Issue:** `00` and `09` state the Auto-Delve toggle is hidden and `autoDelve = "off"` until M5, but do not state whether `Economy` still sets `AutoDelveUnlocked = true` on the zone 1 boss kill during V0.9 or whether `AutoDelve` remote ignores requests until M5.
- **Concrete fix:** Specify that `Economy` sets `AutoDelveUnlocked = true` on zone 1 boss kill in V0.9 (so soft-launch players keep the unlock when M5 ships), while the `AutoDelve` remote is a no-op until M5.

### 6. [Minor] `02-combat-math.md` Ultimates table omits 3 launch heroes
- **Files & sections:** `02-combat-math.md` (Ultimates) vs `03-heroes-summons.md` (Launch roster).
- **Issue:** `02` lists 8 heroes in its `Heroes` column and omits `Kaida Emberfang` (`projectile`), `Juro Galeblade` (`dash`), and `Mirelle Starweaver` (`slash`).
- **Concrete fix:** Add `Kaida` to `projectile`, `Juro` to `dash`, and `Mirelle` to `slash` in `02`.

### 7. [Minor] `Sounds.luau` has no fallback for unpopulated IDs
- **Files & sections:** `09-tech-architecture.md` (Performance), `design_draft.md` (#5, #22 `Audio.luau`).
- **Issue:** `09` defines Part fallbacks for missing `Assets` models so `rojo build` runs cleanly, but specifies no guard for empty/`0` sound IDs in `Sounds.luau` before Creator Store IDs are populated.
- **Concrete fix:** Specify in `Audio.luau` to skip creating/playing any `Sound` whose asset ID is empty or `0`.

## Numeric & Cross-File Verification
- `tools/economy.json` and `tools/econ_sim.py` match `docs/research/sim-v10-results.txt`, `04-economy-progression.md`, and `05-monetization.md` across all quoted milestones, pass deltas, and revenue bands.
- Remaining builder-level detail (no design decision): `PlayerData` friends-in-server count (`IsFriendsWith` in `pcall` on `PlayerAdded`/`PlayerRemoving`, clamped `0..3`).
