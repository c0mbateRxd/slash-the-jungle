# Inventive Catalyst Review — Round 21 (BRAINSTORM)

**5 Blockers, 7 Major, 4 Nit** — Sim-validated but five contradictions break the GrassChopper edge, three force builder guesses, two Roblox-policy gaps reject the build.

## Blockers

**1. Auto-Delve 50% coins, 0 Gems, no time cap (Guardrails 3, 7)** — Sim models 60 min/day active. Auto 18 h/day = 9× sim median coins. 50% bounds rate/min, not total time. **Fix (Segmentation):** Split into Auto-Explore (25% coins, 4 h/day cap) and Auto-Retreat (50% coins, no cap). Bounds Auto to 1× active baseline.

**2. Server position model unvalidated on mobile (Guardrails 4, 8)** — Fixed 1.15× slack. At 200 ms ping, server leads client → rubber-band. No `serverX−reportedX` telemetry. **Fix (Dynamics):** Adaptive slack from RTT EWMA.

**3. Receipt flow assumes unverified ProfileStore callbacks** — Algorithm needs `OnSave`/`OnAfterSave` for `inFlight` tracking. Marked **UNVERIFIED**. If missing, receipts timeout → purchases fail, Robux charged, items not granted. **Fix (Extraction):** `SaveCoalescer` module with Promise queue, polling `LastSavedData` at 10 Hz (1.5 s) as fallback.

**4. Mega-Pod carrier assigned by server, no agency (Guardrail 4)** — Core verb (carry) auto-assigned. Carrier gets 30% slow, 3 s cooldown. Cannot opt in/out. **Fix (Inversion):** Opt-in via `MegaPodAction {action="carry_request"}` (1/s). Server grants first requester within 1.5 m.

**5. DataStore per-key limit unchecked at scale (Guardrail 7)** — 10K CCU = 16.6 MB/min (66% of 25 MB/min). 50K CCU = 83 MB/min → **3.3× limit**. Schedule throttles, events desync. **Fix (Segmentation + Intermediary):** Shard `LiveOps/Schedule/{region}`. Add MemoryStore `LiveOps/Cache` (TTL 60 s) as read-through cache.

## Major

**6. Shiny Secret (1 in 1B) never triggers global announcer** — System ships dead. **Fix:** Lower threshold to 1 in 1M (Shiny Mythic at luck 10 triggers) or defer until Rootgod.

**7. Lucky Summoner (−12% Rebirth 5) sold as "rarer heroes"** — Secret odds double but 42 min saved over 6 h. **Fix:** Split: Lucky (199 R$, luck ×1.5) + Shiny Hunter (449 R$, Shiny 1%→3% permanent).

**8. VIP (150 Gems/day, luck ×1.2) only −8% Rebirth 5** — Pays for itself in Crystals in 2 days but weakest progression speedup. **Fix:** Luck ×1.5 +10% coins (stacks with 2× Coins), 399 R$.

**9. Daily Shop Epic 800 Gems vs 50 Gems summon** — 16× for guaranteed; duplicate = 25 Gems. Never rational. **Fix:** 300 Gems (6×) or guarantee non-duplicate.

**10. Auto-Delve off after 2 hazard hits** — Zone 2: 10–15 waves/run → off every run. **Fix:** Per-session counter or per-depth-tier (Z1:2, Z2:5, Z3+:10) or degrade coin rate (50%→25%→0%).

**11. Rebirth 5 day 6–7, Zone 3 week 1 — content wall for >60 min/day** — At 3 h/day, Rebirth 5 ≈ day 2. Sim doesn't model >60 min. **Fix:** Run sim at 180 min/day. If Rebirth 5 < day 4, ship Zone 3 in M5 or enable infinite Zone 2+ (already in sim).

**12. Hero storage 100 — Saturday heroes fill in 7–10 months** — Then new heroes convert to Gems — collection stops. **Fix:** Raise to 200 (500 bytes) or auto-retire lowest-bonus non-squad hero.

## Nit

**13. Cut width caps at 6 (Blade 25), levels to 100+** — "every upgrade visibly changes cut" breaks. Extend glow past 25.  
**14. Swing speed caps at 20 (4/s), damage scales forever** — Document cap or convert 21+ to +5% cut width.  
**15. Recall hold 2.5 s vs wave block 2.5 s** — Edge case. Set `wave_block_s = 2.6`.  
**16. Double jitter on first LiveOps read** — 0–240 s delay. Use only poll jitter for first read.

## Cross-File Contradictions

| Files | Conflict |
|-------|----------|
| 01 Auto gems:0 vs 04 sim: 4/min active | Sim doesn't model Auto skipping pods |
| 09 ProfileStore OnSave UNVERIFIED vs 13 vendored 1.0.3 | **Critical**: callbacks not checked |
| 08 schedule ≤2 KB vs economy.json 2048 | Per-key limit at 50K CCU unchecked (Blocker 5) |
| 00 sim offline ≤0.25× vs 04 p90 0.50 at 60 min | At 10/20 min/day median=0.50 — most casuals hit cap daily |

## Builder Guesses

1. ProfileStore 1.0.3 `OnSave`/`OnAfterSave` existence (check before M1)  
2. Mobile lag distribution (1.15× slack is a guess)  
3. Auto-Delve 4 h/day cap (not in design)  
4. Mega-Pod carrier opt-in UI (Blocker 4)  
5. Zone 3 in M5 vs infinite Zone 2+ (Major 11)  
6. Hero storage 100 vs 200 (Major 12)  
7. Global announcement threshold (Major 6)

## GrassChopper Edge Guardrails

| # | Guardrail | Status |
|---|-----------|--------|
| 1 | Bag risk every delve | Hold |
| 2 | Deeper = more pay, faster drain | Hold |
| 3 | "One more metre" real choice | Hold |
| 4 | Cutting feels good | **Risk** (Blocker 4, Nit 13) |
| 5 | Jungle fights back | Hold |
| 6 | Boss guards every zone | Hold |
| 7 | Risk-free income side dish | **Risk** (Blocker 1, Major 10) |
| 8 | Short tense loops | Hold |

**Two Risks need Blockers/Majors to become Hold.**

## Verdict

**Do not ship M1 until Blockers 1–5 resolved.** Receipt flow (3) and DataStore scaling (5) are production-blocking. Auto-Delve unbounded time (1) breaks economy. Server position (2) and Mega-Pod carrier (4) degrade feel on real networks.

**Fix Majors 6–12 in M2–M3** before they cement. Lucky/VIP mismatch (7,8) and Daily Shop pricing (9) are monetization leaks. Content wall (11) appears in soft launch if not addressed.

**Nits 13–16 are polish** — fix when system touched.

**Nothing left to change: FALSE** — five Blockers remain.