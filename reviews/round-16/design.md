# Round 16 Design Critic Review

## Findings

### 1. [Blocker] Auto-Delve cannot be turned off in the hub without wasting a Recall
- **Files:** `docs/gdd/01-core-loop.md` (Auto-Delve), `docs/gdd/06-ux-hud-offers.md` (Screen layout), `design_draft.md` (21)
- **What is wrong:** `01` says Auto-Delve can be toggled off *only* in the hub via the Upgrades panel, and that after a normal bank the server keeps Auto `on` and teleports the player to `x = -5 m`. `Autopilot` immediately walks right at `8 m/s`, reaching `x = 0` in **0.625 s**, at which point `06` hides all menu buttons (including Upgrades) and `AutoDelve` remotes are rejected. A player cannot tap Upgrades and toggle Auto off in 0.625 s; their only escape is holding Recall mid-run for `2.5 s`.
- **Fix:** Allow `AutoDelve {on = false}` from anywhere (via a small top-bar "Auto: ON (tap to stop)" chip while `Auto` is active), OR pause `Autopilot` in the hub whenever any panel is open and add a `1.5 s` hub pause after banking when `Auto` is `on`.

### 2. [Major] R15 player avatars break the mobile draw-call and triangle budget
- **Files:** `docs/gdd/12-art-style.md` (Performance budget), `docs/gdd/09-tech-architecture.md` (Performance, Movement), `docs/gdd/06-ux-hud-offers.md` (Settings)
- **What is wrong:** `12` sets a mobile budget of `<= 300` draw calls and `<= 200,000` triangles, leaving room for `12` players in the hub and Mega-Pod lane. `09` keeps players' own R15 avatars. Twelve Roblox R15 avatars with UGC accessories and layered clothing routinely exceed `500` draw calls and `200,000` triangles on their own; `lowGfx` in `06` only hides particles, other players' heroes, and shadows, not other players' accessories.
- **Fix:** In `lowGfx` (and optionally above `8` players in the hub/Mega-Pod), strip or hide other players' `Accessory` and `WrapLayer` instances locally on the client, or cap visible other-player accessories to `0` when frame time exceeds `16.6 ms`.

### 3. [Major] `offer_view` race on hub-to-lane transition can drop `StarterPack` or leave an offer open in the lane
- **Files:** `docs/gdd/06-ux-hud-offers.md` (Offers), `docs/gdd/09-tech-architecture.md` (Networking: `ClientEvent`)
- **What is wrong:** `06` states `onLaneEnter` clears `offers`, while `09` states `ClientEvent {kind = "offer_view", value = "starter"}` is rejected if `"starter"` is not in `offers`. If a player walks past `x = 0` in the same 0.1 s window the client opens the Starter Pack card, `onLaneEnter` clears `offers` first, `offer_view` is rejected (`StarterPack.shownUtc` stays `0`), and no rule closes the open card when `inLane` becomes true.
- **Fix:** In `Hud`/`ClientState`, close any open offer card immediately when `serverX > 0` (`inLane` becomes true), and ignore `StarterPack` offer opens if `Move` input is active.

### 4. [Major] Concurrent `Receipts.luau` saves can trigger duplicate `Profile:Save()` calls
- **Files:** `docs/gdd/09-tech-architecture.md` (Data: Receipts), `design_draft.md` (17)
- **What is wrong:** Step (2) says if a save is `inFlight`, wait for `OnAfterSave` and call `Profile:Save()` once more if the id is missing. If two receipts (`R1`, `R2`) arrive while a save is in flight, both wake up on `OnAfterSave` and both call `Profile:Save()`.
- **Fix:** Use a single per-player `saveQueued` boolean + `saving` loop in `PlayerData.saveAndWait` so at most one follow-up `Profile:Save()` runs regardless of concurrent waiters.

### 5. [Minor] Builder decision gaps and minor contradictions
- **Squad equip when full (`06` Tap counts vs `09` `SetSquad`):** `06` says equipping a hero takes `2` taps (`Squad -> tap hero`), but when all `3` (or `4`) slots are full, the GDD does not specify whether tapping a hero replaces `Squad[3]` (weakest/last), `Squad[1]` (lead), or opens a slot picker (`3` taps). **Fix:** Specify that tapping an unequipped hero when full replaces the lowest-bonus slot (`Squad[#Squad]`), while tapping an equipped hero moves it to `Squad[1]` (lead) or unequips.
- **`MegaPod` active-playtime tracking (`01` Auto-Delve vs `09` Mega-Pod):** `01` says Mega-Pod cuts count toward `Lane.getLastActiveUtc` for playtime Gems, but `09` only has `MegaPod` call `Lane.consumeSwingToken`. Calling it before index validation would credit invalid cuts. **Fix:** Add `Lane.markActive(player)` called by `MegaPod` only after a valid cut, or validate index before `consumeSwingToken`.
- **`Ultimate` dash column-kill parity (`02` Ultimates vs `02` Server checks):** `02` does not explicitly state that `Lane.applyDash` triggers lazy `regrowAt` checks, pays coins, and updates `BestDepth`/`runMaxX` on each killed column. **Fix:** State that `applyDash` routes column kills through the same `killColumn` helper as `CutBatch`.

## Number & Consistency Check
- `docs/gdd/04-economy-progression.md` pacing and pass-effect tables match `docs/research/sim-v8-results.txt` and `tools/economy.json` exactly.
- `Formulas.bossHp(zone)` (`80 * columnHp(100 * zone + 1)`) matches `econ_sim.py` (`80 * hp(100 * zone)`).
- No rejected round 3–15 proposals re-raised.
