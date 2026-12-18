# Round 14 Review — Comprehension Goldfish (BRAINSTORM)

## Comprehension Check
The GDD describes **Slash the Jungle**, a 2.5D side-view Roblox delve game where players walk right to auto-cut vine columns while a Spore timer drains, retreat to the hub (`x <= 0`) to bank Coins before Spore hits 0, buy upgrades, summon anime-archetype heroes with Gems/Crystals, and fight zone bosses for Blade Tiers and Rebirth. Everything in `04-economy-progression.md` matches `docs/research/sim-v8-results.txt` and `tools/economy.json`.

Below are the remaining comprehension gaps, contradictions, and unstated builder decisions found across `docs/gdd/00-master.md`–`13-toolchain.md` and `design_draft.md`.

---

## Findings

### 1. [Major] FTUE steps 6 and 7 fire simultaneously before an upgrade is bought
- **Files & Sections:** `docs/gdd/06-ux-hud-offers.md` (FTUE table, steps 6–7); `docs/gdd/09-tech-architecture.md` (Networking → `ClientEvent`).
- **What is wrong:** Step 6 is described as `"the first upgrade bought in 1 tap"`, yet both `06` and `09` state the server sets **both** step 6 and step 7 at `first bank`. Firing step 6 before the player actually taps Buy makes step 6 redundant with step 7 and hides drop-off between banking and buying the first upgrade.
- **Concrete fix:** Set `FtueStep = 6` on `onBank` (first bank + 50 Gems + unlock Summon/Squad/Shop), and set `FtueStep = 7` on the first successful `Economy.buyUpgrade` (`blade + lungs + speed >= 1`).

### 2. [Major] `MarkHeroSeen` is single-ID at 2/s, breaking the Index red dot on ×10 summons
- **Files & Sections:** `docs/gdd/09-tech-architecture.md` (Networking → `MarkHeroSeen`); `tools/economy.json` (`limits.mark_seen_per_s: 2`); `docs/gdd/06-ux-hud-offers.md` (Visual style → Red dots).
- **What is wrong:** `06` shows a red dot on More → Index for unseen heroes (`Heroes` not in `SeenHeroes`). A new player doing a ×10 summon can unlock 4–8 distinct `heroId`s at once. Sending `MarkHeroSeen {heroId}` one by one when opening Index exceeds the `2/s` limit and silently drops the excess, leaving the red dot stuck on.
- **Concrete fix:** Change `MarkHeroSeen` payload to `{heroIds}` (array of up to 10 strings) or `{all = true}` to mark all currently owned `Heroes` as seen in one call (rate limit `2/s`).

### 3. [Major] Keep Loot trigger vs. `offers` list is ambiguous
- **Files & Sections:** `docs/gdd/06-ux-hud-offers.md` (Offers rules 2–3); `docs/gdd/09-tech-architecture.md` (Networking → `State`, Data → Daily).
- **What is wrong:** `06` rule 3 says `Economy` sends pending offers in `State.offers` and the client reports `offer_view` (`"also Keep Loot each time it shows"`), `"which removes it from the list"`. However, `06` rule 2 and `09` only ever add `"lungs"` and `"starter"` to `offers`; Keep Loot is driven by `PendingKeepLootBag > 0` set in `Lane`. A builder must guess whether `Lane`/`Economy` should also push `"keep_loot"` into `offers`.
- **Concrete fix:** State in `06` rule 3 and `09` (`State`) that Keep Loot is driven solely by `PendingKeepLootBag > 0` (never added to `offers`), and `ClientEvent {kind = "offer_view", value = "keep_loot"}` only logs telemetry and starts the `120 s` `offer_buy` window.

### 4. [Minor] `design_draft.md` requires a `boss victory` UI panel that `06` says does not exist
- **Files & Sections:** `design_draft.md` (Target Files #23 `Hud.luau`); `docs/gdd/06-ux-hud-offers.md` (Offers table, Starter Pack row).
- **What is wrong:** `design_draft.md` #23 tells the builder to implement `boss victory` under `Hud.luau`/`Panels/*.luau`, whereas `06` explicitly states `(the boss itself shows only a toast in the lane)`.
- **Concrete fix:** Change `boss victory` in `design_draft.md` #23 to `boss kill toast (no panel)`.

### 5. [Minor] `01-core-loop.md` omits the Mega-Pod 5 s progress rule
- **Files & Sections:** `docs/gdd/01-core-loop.md` (Server event: Mega-Pod); `docs/gdd/09-tech-architecture.md` (Mega-Pod rules); `tools/economy.json` (`megapod.progress_window_s`, `progress_min_m`).
- **What is wrong:** `01` says the pod drops only if the carrier `"stands still for 3 s, leaves or disconnects"`, omitting `09`'s rule that moving `< 2 m` closer to the hub in any `5 s` also drops it.
- **Concrete fix:** Add `", or makes < 2 m progress toward the hub in 5 s"` to `01-core-loop.md`.

### 6. [Minor] Day-7 login Gem payout wording is ambiguous for Week 2+
- **Files & Sections:** `docs/gdd/04-economy-progression.md` (Currencies → Login streak); `tools/economy.json` (`login`).
- **What is wrong:** `"day 7: 300 Gems plus Hayate Tidecutter the first week ..., 1,000 Gems after"` can be read as either `1,000 Gems` total or `300 + 1,000 = 1,300 Gems`.
- **Concrete fix:** Reword `04` to `"day 7: 300 Gems + Hayate Tidecutter in week 1, or 1,000 Gems total in week 2+"` (matching `economy.json` `day7_after_gems: 1000`).

### 7. [Minor] Default `notes` object missing when `LiveOps/Schedule` is absent
- **Files & Sections:** `docs/gdd/08-liveops-events.md` (Event switching); `docs/gdd/09-tech-architecture.md` (`Events.luau`, `InitState`); `design_draft.md` (#5).
- **What is wrong:** `InitState` sends `notes {version, text}` and `06` compares `notes.version > Settings.notesSeen` (`0`), but `Events.luau` defines no default `notes` when `LiveOps/Schedule` does not exist yet.
- **Concrete fix:** Add `notes = {version = 0, text = ""}` to `Events.luau` defaults in `09` and `design_draft.md` #5.
