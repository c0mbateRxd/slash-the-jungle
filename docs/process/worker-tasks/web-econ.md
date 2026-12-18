# Meta role=chore size=small
# Goal
Web research, today is 2026-12-18. Write report.md (max 1000 words) with a source URL for every number, mark unverifiable items UNVERIFIED. Include formulas exactly as found.
1. Incremental/idle game math used by successful games and design writeups (e.g. Kongregate "Math of Idle Games" parts 1-3, Cookie Clicker, Adventure Capitalist, Clicker Heroes, Pet Simulator, Anime Vanguards): cost growth rates (e.g. cost = base * 1.07^n to 1.15^n), production growth, enemy HP scaling per level/zone (e.g. 1.55^zone), damage formulas (base * multipliers, crits), prestige/rebirth formulas (e.g. sqrt or log of lifetime earnings), typical time-to-first-prestige.
2. Roblox monetization benchmarks: average bookings per DAU (Roblox quarterly reports 2025-2026), typical payer conversion % for Roblox experiences, ARPPU, top game pass and developer product price points in top simulator/anime games, starter pack pricing, how Grow a Garden / Pet Simulator 99 / Anime Vanguards price passes and products.
3. Roblox engagement-based payouts / Premium Payouts 2025-2026 status, and the creator revenue share on game passes and developer products (exact %).
4. Roblox analytics: payer conversion and ARPPU benchmarks published in Creator Analytics docs.
# Files
report.md
# Check
if (-not (Test-Path report.md)) { exit 1 }
