# Fresh Opus 5.5 (high) review — 2026-12-18 (condensed by the conductor; adopted and open items are in docs/gdd/11 "Fresh Opus review")

1. **Blocker — paid randomness reaches restricted players.**
   - The Starter Pack (500 Gems), VIP (500 Gems/day) and luck items all feed the Gem summon. Roblox counts currency bought "directly or indirectly" with Robux (create.roblox.com/docs/production/monetization/paid-random-items).
   - ADOPTED: for restricted players, Robux products add no Gems or luck. Luck cards show odds with and without the boost.
2. **Major — roster [3,2,1,1,1].** Every Legendary is Hayate, and the Starter Pack and day 7 also give Hayate. In a probe of 30 bots over 10 days, 0 owned the Secret.
   - Proposal: [3,2,3,2,1]. OPEN.
3. **Major — sim calibrated only for 60 min/day.** Offline ÷ active income was 0.72 at 20 min a day and 1.46–1.54 at 10 min, against a 0.25 target.
   - ADOPTED: the Dojo pays at most 0.5 × last session's bank (sim v9).
4. **Major — V1 scope too big for one dev (re-raised).**
   - Proposal: V0.9 = M1–M2, minimal summon, Dojo, Starter Pack, Keep Loot, 3 passes.
   - Defer Mega-Pod, Auto, traits, Shiny, the daily shop, darkness, Blood Bloom and the LiveOps poller.
   - OPEN.
5. **Major — days 2–7 repeat the same 200 m for 50–70 min per Rebirth.**
   - Proposal: visible Rebirth unlocks, a shorter later lap, zone 3 ready at launch. OPEN.
6. **Major — Mega-Pod reward.** The +100% server luck every 15 min greys out the 199 R$ Server Luck product, and its 50 Gems are not in the sim.
   - Proposal: +25% for 5 min and about 20 Gems. OPEN.
7. **Major — VIP is underpriced.** 500 Gems/day is about 80–131 R$/day of Crystals, so it pays back in 2–4 days.
   - Proposal: 100–150 Gems/day. OPEN.
8. **Major — Auto-Delve Gems undecided, and Auto is not in the sim.**
   - Proposal: 50% coins and 50% Gems, plus `auto_share` in the sim. OPEN.
9. **Major — hazard misses are not in the sim.** 04 calls this "the safe side", but it is optimistic.
   - Proposal: `miss_rate` 0, 0.3 and 0.6. OPEN.
10. **Major — first minute.**
    - A column takes 1.43 s and the first upgrade adds only +14.8%. Cut width 2 needs 5 levels (about 2 min).
    - The FTUE put the Spore warning at 1:30; it really comes at about 12 s. ADOPTED: timing fixed.
    - Cheaper early Blade levels: OPEN.
11. **Major — no teaching for jump, Skill, Slam or the boss weak point.** ADOPTED: three one-time hints.
12. **Major — payer rate.** 1.3% is a platform average; one developer reported 0.12%.
    - Proposal: model 0.2%, 0.5% and 1.3%, plus extra config-only passes (Dojo time, Dojo slots). OPEN.
13. **Minor — Starter Pack only after the boss (re-raised).**
    - Proposal: a Shop banner from the first bank. OPEN.
14. **Minor — Secret announcement contradiction; "5× easier than AV" is wrong** (it is 1.33× easier than AV and 5× easier than APL). ADOPTED.
15. **Minor — DataStore limits.**
    - A DevForum post gives Get 250 + CCU×40 per minute (devforum.roblox.com/t/datastores-access-and-storage-updates/3597255).
    - The throttling page lists 20 MB/min per universe for the legacy endpoint (create.roblox.com/docs/cloud/guides/data-stores/throttling).
    - The doc's numbers are UNVERIFIED. OPEN (check in M1/M5).
16. **Minor — the Input Action System and StyleSheet are new.** Proposal: an M1 fallback to default controls and plain-table themes. OPEN.
17. **Minor — rubber-band snaps on phones.** Proposal: a `drift_snap` counter and a 250 ms lag test in M1. OPEN.
18. **Minor — Keep Loot sells back a 100% loss.** Proposal: soft-launch test of 100% vs 70% loss. OPEN.
19. **Minor — doc contradictions.** ADOPTED: track-file counts. REJECTED: "ui-2026-12.md missing" (the file exists). OPEN:
    - 07 audio-source wording;
    - the hero rig choice (03 vs 12);
    - `$properties` in default.project.json.
20. **Minor — three overlays in a row at the first boss return.** ADOPTED: Keep Loot and the Starter Pack never show on the same return.
21. **Minor — Recall hold vs Jump on the same thumb.** ADOPTED: no hold while a wave is under 3 s away.
22. **Minor — asset list and fallbacks per milestone.** Partly done in round 16 (Part fallbacks). OPEN: audio list and thumbnail owner.
23. **Minor — Deep Lungs (199 R$) is as strong as 2× Coins (399 R$).** Proposal: show Deep Lungs in the Upgrades panel. OPEN.

**Verdict (Opus):**
- M1–M2 can start now; the package is not ready for a one-pass build of M3–M5.
- Fix the policy hole, the roster, the economy calibration and about a dozen decisions first.
- Soft-launch the loop and read D1 before building Mega-Pod, Auto and traits.
