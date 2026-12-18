# Round 14 Review — Zoom Out (Skeptical Architect)

Checked `docs/gdd/00-master.md`–`13-toolchain.md`, `design_draft.md`, `tools/economy.json`, and `docs/research/sim-v8-results.txt`. All economy numbers and sim v8 milestones match `economy.json` and `sim-v8-results.txt`.

## Findings

1. **[Major] `01-core-loop.md` (Mega-Pod), `02-combat-math.md` (Units), `09-tech-architecture.md` (Mega-Pod rules), `tools/economy.json` (`megapod.spawn_x_m`)**
   Column 1 of the Mega-Pod lane is behind the spawn point. `02` defines 1-based column `i` as `x ∈ [i − 1, i] m` (so column 1 is `0..1 m`), while `megapod.spawn_x_m = 1` puts entrants at `x = 1 m` and `x ≤ 0` exits the lane. Spawning at `1 m` leaves living column 1 behind the player, blocking `MegaPodAction` (which only accepts the first living column ahead within `2 m`) and clamping forward `serverX`.
   **Fix:** Set `megapod.spawn_x_m = 0.5` (the existing `0.5 s` entry grace already ignores `x ≤ 0`), or offset Mega-Pod columns to `x ∈ [1, 61] m` with the pod at `61 m`.

2. **[Major] `01-core-loop.md` (Auto-Delve), `06-ux-hud-offers.md` (Screen layout)**
   Upgrades panel flashes on every Auto-Delve bank. `06` auto-opens the Upgrades panel after each bank, while `01` sets Auto-Delve back to `on` on bank so `Autopilot` immediately walks into `x > 0`, where menu UI hides.
   **Fix:** Suppress auto-opening the Upgrades panel whenever `autoDelve ~= "off"`.

3. **[Major] `05-monetization.md` (Developer products), `06-ux-hud-offers.md` (Offers without pop-up spam)**
   Builder decision left open for the Starter Pack in Shop. `05` says the Starter Pack stays "in the Shop for those 24 h", but `06` ("Shop is a destination") omits it from the Shop contents, leaving placement, countdown display, and hide rules unspecified.
   **Fix:** Add a Starter Pack banner at the top of `Shop` shown only when `StarterPack.shownUtc > 0`, `not StarterPack.bought`, and `now < StarterPack.shownUtc + 86400`, displaying the remaining time.

4. **[Major] `09-tech-architecture.md` (Networking & Data), `design_draft.md` (`Lane.luau`, `Receipts.luau`)**
   Stale `LastKeepLootBag` on a 0-coin out-of-Spore run. `09` keeps `LastKeepLootBag` "until the next out-of-Spore", and `design_draft.md` says `outOfSpore` only opens the Keep Loot screen if `bag > 0`. If `outOfSpore` does not overwrite `LastKeepLootBag = 0` when `bag == 0`, a late receipt can pay an older run's bag. Also, `09` Networking (`KeepLoot`) still says `ProcessReceipt` moves `PendingKeepLootBag` without mentioning `LastKeepLootBag`.
   **Fix:** In `Lane.outOfSpore`, set `LastKeepLootBag = bag` unconditionally (including `0`), and update `09` Networking `KeepLoot` to match `Receipts`.

5. **[Major] `01-core-loop.md`, `09-tech-architecture.md`, `12-art-style.md` (Hub geometry)**
   Builder decisions left open for the hub (`x ∈ [−15 m, 0]`). The docs do not state whether `x = −15 m` has a physical boundary part, whether any 3D Summon/Shop pads exist alongside the 4 HUD buttons, or how the Mega-Pod portal at `x = −10 m` looks when idle vs active.
   **Fix:** Specify in `01` / `12`: no 3D shop pads (HUD buttons only), an invisible boundary wall at `x = −15 m`, and one portal part at `x = −10 m` (dimmed when idle, glowing with timer when active).

6. **[Minor — YAGNI] `10-launch-analytics.md` (Telemetry), `design_draft.md` (`Economy.luau`, `Receipts.luau`)**
   Over-engineered `offer_buy` attribution. `Economy` maintains a 120 s `buy_attribution_s` window from `ClientEvent(offer_view)` and `Receipts` / `PromptGamePassPurchaseFinished` call `Economy.recordOfferBuy` with a key-remapping table—duplicating Roblox's native purchase funnel and `receipt` telemetry.
   **Fix:** Remove the 120 s attribution state and `recordOfferBuy`; if `offer_buy` is kept, log it directly in `Receipts` / `PromptGamePassPurchaseFinished` for the 5 tracked products.

7. **[Minor — YAGNI] `09-tech-architecture.md` (Data), `design_draft.md` (`PlayerData.luau`)**
   Empty `MIGRATIONS` framework in V1. `SchemaVersion` stays `1` and Saturday updates only add keys via `Profile:Reconcile()`. Keep the 3-line `SchemaVersion > 1` kick guard; cut the unused `MIGRATIONS` runner until a breaking schema change exists.

8. **[Minor — Contradiction / Cleanup] `01-core-loop.md`, `02-combat-math.md`, `design_draft.md`**
   - `01` / `02` say "within 2 m ahead" without stating whether retreating (`-x`) swings left or always `+x`. Fix: state auto-swing always targets `+x` (`[serverX, serverX + 2 m]`).
   - `design_draft.md` line 207 lists `setField` twice; line 223 has a leftover duplicate parenthetical `(Keep Loot moves PendingKeepLootBag into Coins...)`.
