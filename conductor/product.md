# Slash the Jungle (codename Rootbound Heroes)
2.5D side-view delve-and-retreat incremental with anime-archetype hero summons, for Roblox, phone first.
Loop: walk right, auto-cut vines → Spore drains → walk back and bank → upgrade and summon → beat the zone boss → Rebirth.
Design source of truth: docs/gdd/00-master.md (files 01–13). Numbers: tools/economy.json, simulated by tools/econ_sim.py.
Players: Roblox, mostly phones. Success targets: D1 ≥ 12%, daily payer conversion ≥ 1.3%, revenue per daily payer ≥ $0.72 (docs/gdd/10).
Non-goals V1: trading, PvP, copied anime characters, external backends, Blender assets.
Edge (docs/gdd/00-master.md "The edge"): every delve risks the bag, deeper pays more and drains faster, the walk back is never free, cutting is the main verb, the jungle fights back, a root boss gates each zone, risk-free income stays a side dish, loops stay 25 s–3 min. Never: open mowing fields, coin-bought area gates, pet eggs as main progression, AFK zones, clickers.
Launch scope: soft launch V0.9 = M1–M4; M5 (Mega-Pod, Auto-Delve, LiveOps schedule, Blood Bloom, darkness, daily shop) only after D1 ≥ 12%. Zone 3 rows + 2 hero rows (data, simulated in M4) ship on the first Saturday after soft launch regardless, by day 7.
Build design: docs/designs/slash-the-jungle-v1.md (copy of design_draft.md).
