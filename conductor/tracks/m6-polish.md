# M6: Final polish pass (owner decision 2026-12-23)
Build and fix everything first; then polish in one go: animations, effects, maps, graphics, UI, sounds.
Ready task files to re-queue (copy to .conductor/tasks/, then advance -Plan -Add): conductor/polish/*.md
- [ ] code-ui-style: Style.luau + restyle all panels
- [ ] code-world-polish: hub props, back-plane foliage, sky, ambient particles, zone 2 palette
- [ ] code-hero-look: chibi hero rigs
- [ ] Generated showpiece meshes (Studio generate_mesh): 2 bosses, Mega-Pod, hub portal, hero accessories; test one first
- [ ] Sounds: fill 22 ids in Sounds.luau (Roblox audio library; ForgeGUI only with owner OK, it costs credits)
- [ ] Animations (GDD 17 polish rows), camera feel pass, before/after captures in Studio
Blender: not installed (GAME_BRIEF bans it; Studio generate_* covers meshes).

## Final pass P0-P8 (2026-12-23, autonomous per owner)
- [x] P1 feel: pacing keys (blade_dmg0 30, swing_base 2.5, width_every 4); clear 10 m at Blade 0 in 11.6 s (sim; was 21.8 s); live ~1 m/s
- [x] P2 map: hub arch removed, stone threshold, wood bank deck, straw dojo mat, grass-green two-tone vines, emitters 42 -> 2 idle
- [x] P3 rigs/VFX: bigger hero torso + eye glint; blade swings on LaneView.onSwing (real targets) not a timer
- [x] P4 audio: 23 cues on official Roblox/PSE/APM ids, 22/22 load (docs/audio-cues.md); owner ear-check still open
- [x] P5 UI: Invite in hub menu row; phone A06 HUD ends at 22% height; touch targets >= 44 px
- [x] P6 security: fuzz of 42 remotes (6,174 calls + 600 flood) found 0 crashes, mints or lockouts; #5 accepted risk (docs/review/server-2026-12.md); #7 upgrade_buy logged; #10 rollOne returns false
- [x] P7 cleanup: 6 regenerable scratch outputs removed, LaneView constants into Theme.lane, 2 stale shortcut notes resolved (5 real V1 limits kept), 0 unreferenced modules; the 4 print calls are intentional (ProfileStore, DevPerf, SELFTEST)
- [x] P8 perf: render CPU 3.9 ms, GPU 2.1 ms, server 0.07 ms, 0.8/3.6 kbps; ship report in docs/ship-readiness.md (owner steps: product ids, sound ear-check, real phone, publish)
