# Comprehension Review — Round 20

**What this proposes:** *Slash the Jungle* is a 2.5D side-view Roblox delve game where players walk right along a vine lane, auto-cut columns while a Spore bar drains, and walk back to the hub (`x ≤ 0`) to bank coins before Spore hits 0 (which loses the unbanked bag). Coins buy three upgrades (Blade, Lungs, Swing Speed), Gems and Robux Crystals summon original anime-archetype heroes whose bonuses multiply swing damage, zone bosses grant ×7 Blade Tiers and unlock Rebirth, and an offline Dojo earns coins while away; soft launch ships M1–M4 first, followed by M5 (Mega-Pod, Auto-Delve, `LiveOps/Schedule`, Blood Bloom, darkness, daily shop).

**How the system works, per these docs:** Pure math (`Formulas.luau`, `SummonOdds.luau`, `OfferRules.luau`) and `Economy.json` are shared between the Python simulator (`tools/econ_sim.py`) and Roblox server/client, verified by `Parity.json` and `SelfTest`. The server owns all authoritative state (`serverX`, vine HP tables, token-bucket cut validation, ProfileStore saves, `ProcessReceipt` with a 50-ID cache), while the client handles immediate pooled visuals, `InputActionSystem` controls, and `State`/`InitState` UI.

---

## GrassChopper-Edge Guardrails (00-master.md)

All 8 guardrails hold across `00`–`13`, `economy.json`, `sim-v10-results.txt`, and `design_draft.md`. No rule, product, or feature removes delve risk, breaks depth scaling, sells a skip or free Recall, sidelines cutting, or turns the game into an open-field grass simulator.

---

## Findings

### 1. Major — Contradiction and missing launch code in `Events.luau`
- **Where:** `00-master.md` ("Launch scope"), `08-liveops-events.md` ("Player-count codes"), `09-tech-architecture.md` ("Soft-launch stubs"), `design_draft.md` (#5).
- **What is wrong:** `00-master.md` says soft launch includes "codes from the `Events.luau` defaults table," and `09-tech-architecture.md` says "Codes stay in More with one launch code in `Events.luau`." However, `design_draft.md` #5 sets `Events` defaults to `codes = {}` (empty), and no file states the launch code string or its Gem reward. A builder cannot implement `Events.luau` without inventing both.
- **Concrete fix:** Define the launch code in `08-liveops-events.md` and `design_draft.md` #5 (e.g., `codes = {{code = "ROOTBOUND", gems = 100, expiresUtc = 0}}`), or remove the one-launch-code requirement from `00` and `09`.

### 2. Minor — `Input.luau` wave-block dependency conflicts with client load order
- **Where:** `06-ux-hud-offers.md` (final paragraph), `09-tech-architecture.md` ("Folder layout" client load order).
- **What is wrong:** `06` states the Recall button does not start a hold while a warned thorn wave is `< 2.5 s` away (`recall.wave_block_s`), "client-only in `Input`." However, `09` loads `Input` *before* `LaneView` (which receives `Hazard` warnings) and does not store active `Hazard` warnings in `ClientState`. A builder must decide how `Input` reads wave arrival times without a require cycle.
- **Concrete fix:** Specify in `09-tech-architecture.md` that `ClientState` (loaded before `Input`) caches active `Hazard` warnings `{x, atUtc}` (or exposes `isWaveWithin(seconds)` using `serverX` and `12 m/s` wave speed), and `Input` reads `ClientState`.

### 3. Minor — Unspecified Rebirth cosmetic values and chat-tag priority
- **Where:** `04-economy-progression.md` ("Rebirth"), `05-monetization.md` ("Game passes" VIP), `12-art-style.md`, `tools/economy.json`.
- **What is wrong:** `04` lists Rebirth 1–5+ cosmetic unlocks (`blade_glow_colour`, `hub_banner`, `cut_trail`, `title_tag`, `vine_skin`, cycling trail colours), but no file specifies the hex colours for Blade glow, cut trails, or Rebirth vine skins, nor how `[R4]` interacts with VIP's `[VIP]` chat tag if a player has both.
- **Concrete fix:** Add the 5–6 hex colour values (e.g., matching `Zones` or rarity hexes) to `Config/Zones.luau` or `Economy.json`, and state in `04`/`05` whether `[VIP]` and `[R4]` both display (e.g., `[VIP][R4]`) or one takes precedence.

### 4. Minor — Redundant/contradictory `skipBelow` range check in `UpdateSetting`
- **Where:** `09-tech-architecture.md` ("Networking" `UpdateSetting`), `06-ux-hud-offers.md` ("Settings").
- **What is wrong:** `09` states `UpdateSetting` range-checks `skipBelow` to integer `1–3` "(the control is hidden with the skip pass)" and *also* says "`skipBelow` clamped to 3 without the skip pass." If the range check is `1–3` for everyone, clamping to `3` without the pass is dead logic; if pass owners can set `4–5`, the `1–3` check contradicts it.
- **Concrete fix:** Clarify `UpdateSetting` in `09` to: "`skipBelow` integer `1–3` (clamped to `1..3`; control hidden when `skip_anim` is owned)."

### 5. Minor — Upgrade card tie-breaker and `Assets.HeroRig` listing
- **Where:** `04-economy-progression.md` ("Upgrade cards"), `09-tech-architecture.md` ("Performance"), `12-art-style.md` ("Direction").
- **What is wrong:** (a) `04` says "cheapest affordable card on top" without stating the order when two cards tie in price or none are affordable (builder must pick). (b) `09` lists `ReplicatedStorage.Assets` contents (`Hair`, `Pod`, `MegaPod`, `Boss<zone>`) but omits `Assets.HeroRig` named in `12`.
- **Concrete fix:** State fixed tie-break order `blade → lungs → speed` in `04`, and add `Assets.HeroRig` to `09` line 120.
