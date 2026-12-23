# Prompt audit p06: gacha, luck, hourly banners and summon cutscenes

**Verdict:** the math and server core are in place, but the reveal experience, the odds display and restricted-market rejection fall short of the prompt. 96 requirements: 46 done, 37 partial, 7 missing, 6 need Studio.

Audited against `docs/review/prompts/p06.md`. No code was changed. Checks run for this audit: `rojo build` ok, `selene src` 0 errors, legacy `wait`/`spawn`/`delay` grep 0 matches, `econ_sim.py --test` ok, `econ_sim.py --parity` ok with `Parity.json` unchanged. Studio was not opened.

Paths are short: `SummonOdds` = `src/shared/SummonOdds.luau`; `Summon` = `src/server/Features/Summon.luau`; `Panel`, `Reveal`, `Stage`, `Index` = `src/client/Features/SummonPanel.luau`, `SummonReveal.luau`, `SummonStage.luau`, `IndexPanel.luau`; `Econ` = `src/shared/Config/Economy.json`.

Not scored: the prompt's working instructions (read docs and Studio first, model routing, single Studio writer, commit after each wave). The repo cannot prove how they were followed.

| # | Requirement (short) | Status | Evidence | Gap / what to do |
|---|---|---|---|---|
| 1 | Server-authoritative gacha; one `SummonOdds` drives rolls and client odds | DONE | Summon:252-261, Panel:157-158 | |
| 2 | Banner rotates every UTC hour, same on server and client | DONE | SummonOdds:66-83, Panel:243 | |
| 3 | 3 spotlight heroes: center 50%, sides 20% each, rest 10% split evenly, high-tier | DONE | SummonOdds:72-100, Econ:127 | |
| 4 | Live MM:SS countdown to next rotation | DONE | Panel:241-245 | |
| 5 | Pity 50 / 400 shared across Gems, Crystals and banners | DONE | SummonOdds:155-171, Econ:129-130 | |
| 6 | `FinalLuck` formula, capped at `luck_cap` | DONE | SummonOdds:48-62 | |
| 7 | BaseLuck: 0.05 per Rebirth | DONE | SummonOdds:49, Econ:64 | |
| 8 | Index milestones +5/10/15% at 10/20/30 unique heroes | DONE | SummonOdds:30-38, Summon:164, Econ:126 | |
| 9 | Potions +0.5 / +1.0, Server Luck +1.0, Mega-Pod +0.25, event luck | DONE | Summon:157-169, src/server/LiveOps.luau:240-250 | |
| 10 | Every 10th summon is ×2 (`SummonCount`, default 0) | DONE | SummonOdds:41-43, Summon:254-255, DataSchema.luau:56 | |
| 11 | Badge glows gold "2× BONUS ROLL!" / "Bonus Roll in N" | DONE | Panel:208-210, 403-407, Strings.luau bonusNow | |
| 12 | Elixir: flat luck, one roll, consumed atomically, not doubled by bonus | DONE | SummonOdds:54, Summon:244-250, 323-327 | |
| 13 | Elixir is named "Rootheart Elixir" | PARTIAL | Strings.luau:76 `"Elixir x%d"` | "Rootheart" appears nowhere. Rename the string. |
| 14 | Elixir granted from boss and milestone rewards, never paid in restricted markets | PARTIAL | src/server/Features/Playtime.luau:50, Econ:660 | Only the 45 min playtime milestone (and admin). No boss grant. |
| 15 | PassMult: Lucky ×2, VIP ×1.5 (non-restricted) | DONE | SummonOdds:55-60, Summon:170-171 | |
| 16 | Luck multiplies Legendary+ weights only; normalize to 100% | DONE | SummonOdds:104-115 | |
| 17 | `Economy.json`, `econ_sim.py`, `Parity.json` in sync; both checks pass | DONE | tools/econ_sim.py:27-42, 277-307 | Sim pacing ignores bonus roll and index luck (econ_sim.py:74). |
| 18 | New save fields with non-nil defaults: `SummonCount`, `Elixirs`, `LockedHeroes`, `AutoConvert`, `IndexClaimed` | DONE | src/server/Data/DataSchema.luau:56-60 | |
| 19 | Auto-Summon toggle in Summon panel, hub only | PARTIAL | Panel:307-324, 418-427, 510-519 | Works, but every pull waits for a tap (Panel:318, Reveal:449-456), so it is not hands-free. |
| 20 | Auto-Summon stops on Mythic/Secret/Shiny, NEW hero, storage cap, no funds | PARTIAL | Panel:310-313, 538-545 | No storage-cap stop. A full box can turn a plain copy into Gems and the loop goes on. |
| 21 | Per-rarity Auto-Convert toggles (Rare/Epic/Legendary) | DONE | Panel:36-48, 435-444, Summon:364-377 | |
| 22 | Filters merge Awakening stars, then turn 5★ overflow into Gems / Trait Scrolls | PARTIAL | Summon:231-266 | With a filter on, **every** duplicate becomes Gems, even at 0★, so the player loses stars. No Trait Scrolls. Merge until 5★, convert only after. |
| 23 | Safety lock: never auto-convert Shiny, Mythic, Secret, new or Locked | DONE | Summon:231-241, 603-610 | |
| 24 | Hero Lock / Favorite per hero UID | PARTIAL | Summon:353-361, Index:230-249 | UI locks all copies of a hero at once, not one UID. No lock in the Squad screen. |
| 25 | Hero Index: unowned silhouettes | DONE | Index:115-129, 206 | |
| 26 | Index Shiny and 5★ badges | DONE | Index:218-228 | |
| 27 | Claimable milestone luck boosts | PARTIAL | Index:261-287, Summon:164 | Bars only; luck applies automatically. No claim action. `IndexClaimed` is never read. |
| 28 | Dedicated 3D stage at (0,-500,0), pooled client stage | DONE | Stage:28, 191-264 | |
| 29 | Dark enclosed cosmos/shrine dome hiding daytime lighting | PARTIAL | Stage:200-214 | A plain dark box, no dome or shrine art; world lighting and atmosphere are not overridden. |
| 30 | Floor sigil (`Decal`) + subtle `PointLight` | PARTIAL | Stage:216-219 | Plain neon disc, no Decal. |
| 31 | Dramatic hero rim spotlights | PARTIAL | Stage:221-228 | Two PointLights, not SpotLights. |
| 32 | Pre-pooled emitters, sky-pillar Beams, expanding shockwave rings, pedestal | DONE | Stage:220, 230-264, 522-528 | The "rings" are solid neon discs. |
| 33 | Actual full-scale hero with signature weapon | STUDIO-ONLY | Stage:319-329, src/server/Features/HeroModels.luau:57-71 | Force a Legendary+ reveal and check size and weapon on several heroes. |
| 34 | Hero is animated and strikes a signature pose | MISSING | Stage:309-316 (all parts anchored) | Static model. Add an idle or pose animation, keeping only the root anchored. |
| 35 | Body / ground elemental aura on the stage hero | MISSING | `HeroAura` is not used by Stage | Attach the hero's aura to the stage clone. |
| 36 | Honest escalation to the rolled rarity only, no fake near-misses | DONE | Reveal:334-355, Stage:423-431 | |
| 37 | Rare 0.8 s: blue crystal burst, scale-in card, chime | PARTIAL | Reveal:24, 286-287, 511; DataSchema.luau:113, Econ:551 | Default `skipBelow` is 3, so Rare gets no burst, scale-in or chime. When enabled it runs about 1.0 s, with a ring rather than crystals. |
| 38 | Epic 1.4 s: purple 4-point star, 2 pulses, sparkle burst, chime + sparkle SFX | PARTIAL | Reveal:274-297, 340-347; DataSchema.luau:113 | Also silent and instant by default. Orb instead of star, no sparkle burst or second SFX, about 1.3 s. |
| 39 | Legendary total about 2.6 s, UI then 3D stage, Scriptable camera | DONE | Reveal:24, 349-350, Stage:108-112, 568, src/client/Camera.luau:163 | |
| 40 | Legendary: vignette, gold 8-point star pulsing 3×, rising rumble, white flash | PARTIAL | Reveal:339-347, Stage:594-607 | Flat dim, round orb, a whoosh instead of a rumble. Flash is there. |
| 41 | Legendary: gold beam, ground shockwave, orbiting sparks | DONE | Stage:451-477, 515-532 | |
| 42 | Legendary: hero lands and poses with weapon | MISSING | Stage:443-448 | The hero just appears. |
| 43 | Legendary: rarity banner, `1 in X` odds, choir hit | PARTIAL | Stage:491-497, 616; Sounds.luau summon_legendary | Banner and odds exist (base rarity odds). The sound is a chime cluster, not a choir. |
| 44 | Mythic 3.8 s full stage drama | DONE | Reveal:24, Stage:110 | |
| 45 | Mythic: vignette, crimson lightning/star implosion | PARTIAL | Reveal:339-347 | Only a coloured orb that grows. |
| 46 | Mythic: 0.25 s silence, camera punch-in, rock crater burst | DONE | Stage:110, 543-563 | |
| 47 | Mythic pillar: dark core `LightEmission = 0` + fiery rim `1` | PARTIAL | Stage:165, 416-417, 456-459 | Every beam has `LightEmission = 1`, so the dark core does not read dark. Set 0 on the Mythic core. |
| 48 | Mythic hero aura | MISSING | Stage (no aura) | See #35. |
| 49 | Mythic: typography slam, bass drop, ducked music | PARTIAL | Stage:574-578, src/client/Audio.luau:59-83 | Ducking works. Text only fades in; no slam and no bass cue. |
| 50 | Secret 5.0 s: prismatic pulse, multi-ring, 0.5 s silence | DONE | Stage:111, 409-414, 468-476 | |
| 51 | Secret: 2-frame `ColorCorrectionEffect` impact flash, gated by reduced motion | PARTIAL | Stage:595, 608, 624-631 | Coded, but the white flash frame is still fully opaque on top, so it cannot be seen. Fire it after the fade. |
| 52 | Secret: camera orbit, prism beams, floating shards | DONE | Stage:89, 533-542, 564 | |
| 53 | Secret: full hero animation and aura | MISSING | Stage:309-316 | See #34, #35. |
| 54 | `SECRET` / `✦ SHINY SECRET ✦` title | PARTIAL | Stage:491, 499-505 | Title says `SECRET`; `✦ SHINY ✦` sits on a separate tag line. |
| 55 | Secret / Shiny Secret: server-wide announcement banner + gong | PARTIAL | Summon:182-227, src/client/ChatTags.luau:54-69 | Only Shiny Secret is announced, only as a chat line. No banner; the `announce` sound (Sounds.luau:175) is never played. |
| 56 | Shiny: diamond-glitter burst | PARTIAL | Stage:621-623 | Legendary+ only. Rare/Epic Shinies and the grid get none. |
| 57 | Shiny: rainbow rim shimmer | MISSING | — | Add it to the stage and result cards. |
| 58 | Shiny: extra glitter chime | PARTIAL | Sounds.luau:170 | `shiny` cue defined, never played. |
| 59 | Shiny badge and glowing `NEW!` tag on first discovery | PARTIAL | Reveal:412-425, Stage:499-506 | Cards show plain "NEW" text with no glow and no `✦ SHINY ✦` badge. |
| 60 | ×10: one ceremony for the highest rarity, respects `skipBelow` and Skip Pass | DONE | Reveal:513-523, Panel:336-338 | |
| 61 | ×10 grid: ViewportFrame portraits, 0.06 s flip-in | DONE | Reveal:58, 469-499 | |
| 62 | Grid: glowing borders on Legendary+ / Shiny / NEW | PARTIAL | Reveal:406 | Every card has the same rarity stroke. No glow. |
| 63 | Instant "Equip Best" / "Summon Again" buttons | PARTIAL | Reveal:200-207, 532-534, Panel:338 | **Both buttons only close the grid**: the return value of `SummonReveal.play` is ignored. |
| 64 | Camera, lighting, effects and HUD restored; clones and emitters parked on skip, respawn or new roll | DONE | Stage:331-401, 646-663, 682-691 | |
| 65 | "Odds / Details" button on Summon and Trait screens (not an `(i)` icon) | PARTIAL | Panel:428-433, src/client/Features/SquadPanel.luau:213-229 | Summon has it. Trait screen shows odds inline, no such button. |
| 66 | Odds panel: every rarity and every hero percentage | DONE | Panel:157-172 | |
| 67 | Odds reflect `FinalLuck`, featured split, Bonus Roll, Elixir | PARTIAL | Panel:94-125 | Event luck and pet luck are left out, so shown odds differ from the real roll. |
| 68 | Odds reflect Blood Bloom Shiny ×3 | PARTIAL | Panel:153 | Always shows the base 1%. |
| 69 | At least 4 digits past the first non-zero digit | PARTIAL | SummonOdds:129-136, Panel:64-72 | Summon panel is right. Trait screen uses `SummonPanel.percent`, one digit short. |
| 70 | Disclaimer "Probabilities are rounded and may not sum to exactly 100%." | PARTIAL | Panel:173, Strings.luau disclaimer | Missing on the Trait screen. |
| 71 | Live counters: Legendary X/50, Mythic Y/400, Rootborn Z/1,500, Bonus N/10 | PARTIAL | Panel:146-152, SquadPanel.luau:215-222 | Rootborn counter only on the Trait screen, without the `/1,500`. |
| 72 | `PolicyService` check, fail closed | DONE | src/server/Data/PlayerData.luau:199-206, 237-244 | |
| 73 | Restricted players summon with earned Gems only; Crystals hidden and rejected | DONE | Panel:199, Summon:310-312, Meta.luau:100 | |
| 74 | Restricted: paid Scrolls, Lucky, potions, Server Luck hidden in UI | DONE | ShopPanel.luau:237, 276, Products.luau:29, 47-52 | |
| 75 | Those items hard-rejected on the server | PARTIAL | src/server/Features/Receipts.luau:146-149, Summon:157-169 | `restricted = { hidden = true }` has no grant, so Receipts falls back to the full grant. Potion and server luck also apply to restricted rolls. Lucky and VIP are correctly ignored. |
| 76 | No yields between check, deduct, pity/counter and grant | DONE | Summon:322-330, 252-269 | |
| 77 | `RemoteGuard`; count only 1 or 10; lock/convert ownership checked; no zero-value result | DONE | Summon:31, 303, 355, 370, 622-647 | |
| 78 | SelfTest: odds sum to 1 at luck 1/5/10/25 and with banner | DONE | SummonOdds:226-229, 267-280 | |
| 79 | SelfTest: bonus on multiples of 10; Elixir once, not multiplied | DONE | SummonOdds:258-262, Summon:588-593 | |
| 80 | SelfTest: pity at exactly 50 / 400 / 1,500 | DONE | SummonOdds:339-351 | |
| 81 | SelfTest: 10,000 rolls match displayed odds | PARTIAL | SummonOdds:308-331 | Checks Rare, Epic and the three banner heroes only; not Legendary/Mythic/Secret rates. |
| 82 | Security and compliance tests | PARTIAL | Summon:588-610, src/shared/OfferRules.luau:214-255 | No test that a restricted Crystals summon or restricted receipt is refused. |
| 83 | Creator Store VFX textures (stars, god-rays, sigil, rings, flares, flipbooks) | MISSING | Stage:146-171 sets no `Texture` | Default particle sprite, untextured beams, UI-frame rays. |
| 84 | Rarity SFX: charge hum, pulse ticks, fanfares, glitter, gong | PARTIAL | Sounds.luau:135-178 | No pulse ticks; charge is a whoosh; glitter and gong never played (#55, #58). |
| 85 | Imported models scrubbed (`script_grep` = 0 foreign scripts) | STUDIO-ONLY | — | Run `script_grep` over the place. |
| 86 | Summon panel: showcase, countdown, tracker, Elixir, Auto-Summon, filters, odds, ×1/×10 buttons | DONE | Panel:364-488 | The 3-hero showcase is names only, no portraits. |
| 87 | Audio ducking in `Audio.luau` | DONE | Audio.luau:59-83, 224-226 | |
| 88 | Keep delve loop, 30 heroes, Base plots, 6 pets | DONE | Econ:`roster` [8,7,6,5,4], `pets.cost` (6), src/server/Features/BasePlots.luau | |
| 89 | Zero hot-loop `Instance.new` / `Destroy` | DONE | Stage:254-264, Index:157-186 | Reveal cards are built per reveal (Reveal:253-258), not per frame. |
| 90 | Budgets: ≤16.67 ms, ≤300 lane draw calls, ≤40 emitters, ≤800 MB | STUDIO-ONLY | docs/ship-readiness.md (no gacha measurement) | Profile during ×10 and a Secret reveal. The doc's lane p95 is 17.8 ms. |
| 91 | `rojo build`, `selene`, legacy-call grep, econ `--test` / `--parity` | DONE | Run for this audit | |
| 92 | Studio playtest: `SELFTEST OK`, no errors, warnings or failed loads | STUDIO-ONLY | src/server/SelfTest.server.luau:45-55 | Re-run on the current place. |
| 93 | Live test of every gacha path, including skip restore, restricted mode, 10 multi-pulls with no leak | STUDIO-ONLY | src/server/AdminQA.luau:74-90 (forced reveals) | Play each path. |
| 94 | Phone and desktop screenshots of banner, odds, three reveals, grid, Index | STUDIO-ONLY | — | Capture and check clipping on phone landscape. |
| 95 | Docs synced | PARTIAL | docs/gdd/03-heroes-summons.md:30 | Luck formula has no bonus roll, Elixir or index luck; no banner section. |
| 96 | "Gacha & Cutscene Report" (math, screenshots, cue IDs, perf) | PARTIAL | docs/audio-cues.md:18-22 | Only the cue list exists. No report file. |

## Top 10 gaps by player impact

1. **Rare and Epic pulls are silent and instant by default** (#37, #38): `skipBelow = 3`. These are most pulls. Lower the default, or play a short pop below it.
2. **"Equip Best" and "Summon Again" do nothing** (#63): handle the return value at Panel:338.
3. **The stage hero is a statue**: no animation, pose, landing or aura (#34, #35, #42, #48, #53).
4. **The VFX look like placeholders**: no textures, a box room, disc "rings", a plain sigil (#29-32, #83).
5. **Auto-Convert destroys star progress** (#22): duplicates below 5★ become Gems.
6. **Auto-Summon needs a tap after every pull** (#19).
7. **Secret pulls barely reach the server**: only Shiny Secret, a chat line, no banner or gong (#55).
8. **Shiny pulls feel ordinary**: no chime or shimmer, and no glitter below Legendary (#56-59).
9. **UI escalation is one orb for every rarity**: no stars, vignette or implosion, no choir or bass cues (#40, #43, #45, #49).
10. **The Secret impact flash is invisible** (#51).

**Fix before a public launch, though players will not notice at first:** shown odds omit event luck, pet luck and Blood Bloom Shiny (#67, #68), and the server does not refuse hidden paid items for restricted players (#75). Both are paid-random-item compliance risks.
