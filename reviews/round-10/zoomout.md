# Round 10 Review — Zoom Out (Skeptical Architect)

### 1. [Blocker] Global announcements & MemoryStore lock still in `design_draft.md`
- **Where:** `design_draft.md` (Technical Plan diagram; Alternatives Considered → Alternative C) vs `docs/gdd/03-heroes-summons.md` (Variants and traits → Announcements) and `docs/gdd/11-risks-alternatives.md` (Rejected or narrowed in round 9).
- **Problem:** Round 9 moved global announcements and the `MemoryStoreService` 10 s lock out of V1 because no V1 summon is rarer than 1 in 1,000,000. `design_draft.md` still specifies `announce (MemoryStore lock)` in the architecture diagram and Alternative C.
- **Fix:** Remove the MemoryStore lock from `design_draft.md` (Technical Plan and Alternative C). Keep only the in-server `Announce` remote (1 per 10 s per server) in V1.

### 2. [Blocker] Mega-Pod spawn at `x = 0` immediately triggers `x ≤ 0` exit
- **Where:** `docs/gdd/01-core-loop.md` (Server event: Mega-Pod) vs `docs/gdd/09-tech-architecture.md` (Networking → `MegaPodAction`) and `tools/economy.json` (`megapod`).
- **Problem:** `01-core-loop.md` spawns Mega-Pod entrants at `x = 0, z = 40`. `09-tech-architecture.md` states a player without the pod leaves the Mega-Pod lane by walking to `x ≤ 0` (and the pod delivers at `x ≤ 0.5 m`). Spawning at `x = 0` satisfies the exit condition on frame 1. In addition, `MegaPodAction` `{action = "cut" | "carry", index}` does not specify server reach validation.
- **Fix:** Spawn Mega-Pod entrants at `x = 1 m, z = 40` and trigger voluntary exit at `x < -0.5 m` (or `x ≤ 0` after a 1 s entry grace). Validate `MegaPodAction`: `cut` only on `index == firstLivingColumn` within `reach_m` (2 m) of `serverX`; `carry` only when `carrier == nil`, `regrab_cooldown_s` (1 s) has elapsed, and `serverX` is within `pod_reach_m` (1.5 m) of `podX`.

### 3. [Major] Weak-point clock contradiction & `Lane.luau` god-module
- **Where:** `docs/gdd/02-combat-math.md` (Bosses) vs `docs/gdd/09-tech-architecture.md` (Networking) and `design_draft.md` (#13 `Lane.luau`, #14 `Combat.luau`).
- **Problem:** `02-combat-math.md` states the weak-point clock lives in `Combat`, whereas `09-tech-architecture.md` and `design_draft.md` put it in `Lane`. Meanwhile, `design_draft.md` #13 makes `Lane.luau` own monetization offer state (`StarterPack` trigger, `LastLungsOfferUtc`, `PendingKeepLootBag`) alongside physics, vine HP, bosses, and hazards.
- **Fix:** Keep the weak-point clock in `Lane` (next to `bossHp`) and update `02-combat-math.md` to say `Lane`. Move offer triggers (`StarterPack`, `LastLungsOfferUtc`) out of `Lane` into `Economy` via `onBossKill` / `onOutOfSpore` callbacks wired in `Bootstrap.server.luau`.

### 4. [Major] Dead `hazardEnabled` flag & missing Admin Abuse Mega-Pod interval
- **Where:** `docs/gdd/08-liveops-events.md` (Recurring events; Event switching without republishing), `docs/gdd/09-tech-architecture.md` (`Events.luau`), and `design_draft.md` (#5, #18).
- **Problem:** `Events.luau` defines `hazardEnabled = true`, which nothing in the GDD or `Lane.luau` ever reads or sets to `false` (YAGNI). Conversely, `08-liveops-events.md` requires Admin Abuse to run Mega-Pods every 5 min (`300 s` instead of `900 s`), but `Events.luau` has no `megapodIntervalS` key, so a builder cannot switch Mega-Pods to 5 min via `LiveOps/Schedule`.
- **Fix:** Remove `hazardEnabled` from `Events.luau` and `08-liveops-events.md`. Add `megapodIntervalS = 900` (clamped e.g. `60..3600`) to `Events.luau`, read by `MegaPod.luau`.

### 5. [Major] Undefined "first session" gate for join card & 0/1-based index mixing in `Formulas.luau`
- **Where:** `docs/gdd/06-ux-hud-offers.md` (Offers without pop-up spam) and `design_draft.md` (#6 `Formulas.luau`).
- **Problem:**
  1. `06-ux-hud-offers.md` skips the join card "always in the player's first session, so it never covers the FTUE", but `DataSchema` has no first-session flag. If a new player disconnects at 10 s and rejoins, `LoginStreak == 0` would show the join card over FTUE.
  2. `design_draft.md` #6 mixes 1-based column index `i` (`columnHp(i)`, `columnCoins(i)`, `coinsPaid(i, ...)`) with 0-based depth `d` (`regrow(d)`), inviting off-by-1 bugs.
- **Fix:** Gate the join card on `FirstBankDone == true` in `PlayerData.sendInitState`. Standardize `Formulas.luau` on 1-based column index `i` (`regrow(i)`), converting `d = i - 1` internally.

### 6. [Minor] `Announce` missing from `Receipts.luau` & shared 10 s throttle
- **Where:** `docs/gdd/09-tech-architecture.md` (Networking → `Announce`), `docs/gdd/05-monetization.md` (`+100% Server Luck`), and `design_draft.md` (#17 `Receipts.luau`).
- **Problem:** `05-monetization.md` requires naming the Server Luck buyer in the server, but `design_draft.md` #17 (`Receipts.luau`) never fires `Announce`. Sharing one 10 s server throttle with `pull` also means a paid Server Luck announcement can be dropped if a rare pull occurred < 10 s earlier.
- **Fix:** Fire `Announce {kind = "server_luck", playerName = player.Name}` from `Receipts.luau` on Server Luck grant, and apply the 10 s throttle per `kind` (`pull` vs `server_luck`).
