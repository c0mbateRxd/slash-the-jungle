# Prompt audit p04: signature weapons, anime combat VFX and hit-feel

**Verdict:** Plumbing is in (pooled weapons, trails, auras, crater, shake), but the anime combat layer mostly is not, and Slam can't be triggered. 87 requirements: 33 DONE, 27 PARTIAL, 13 MISSING, 14 STUDIO-ONLY.

Source: `docs/review/prompts/p04.md`. Code was read at commit `4b3118d`. No code changed. Nothing was run in Studio, so STUDIO-ONLY rows are open, not passed.

File names used below: `BV` = `src/client/Features/BladeVisual.luau`, `HSV` = `src/client/Features/HeroSwingVfx.luau`, `CFX` = `src/client/Features/CombatFx.luau`, `Aura` = `src/client/Features/HeroAura.luau`, `Squad` = `src/client/Features/SquadView.luau`, `Heroes` = `src/shared/Config/Heroes.luau`, `Theme`, `Fx`, `LaneView`, `Camera` = `src/client/*.luau`.

| # | Requirement (short) | Status | Evidence | Gap / what to do |
|---|---|---|---|---|
| **Process and boundaries** | | | | |
| 1 | Read rules, GDD and code, inspect weapons, animations, `Fx`, `Pools` first | DONE | `docs/research/vfx/web-rbx-vfx.md`; commit `32af77b` | None |
| 2 | Architecture lock, then parallel swarm build, then serial Studio assembly by one writer | PARTIAL | commits `b3eccf6`, `ce9fb84`, `5333138`, `0871c81`, `3a36156` (worker builds) | No lock document. The Studio single-writer rule can't be checked from the repo |
| 3 | Model routing: Sonnet for engine, Haiku for assets/config/docs, no Opus subagents; use other agents on this and the previous prompt | DONE | commit subjects `b3eccf6` (Haiku), `ce9fb84`, `5333138` (Sonnet) | Only commit labels prove it |
| 4 | Atomic commit after each wave (1 to 4) | PARTIAL | `git log`: one commit and merge per task | No wave commits; no Wave 4 commit at all |
| 5 | `.luau` edited only in `src/` | DONE | `default.project.json:188-205` | None |
| 6 | Keep server-authoritative combat, economy, anti-cheat | DONE | `src/server/Features/Ultimate.luau:121`; VFX modules fire no currency remote (`CFX:1-2`) | None found by reading; not playtested |
| 7 | Keep May 2026 compliance | STUDIO-ONLY | `docs/gdd/18-roblox-rules.md` | Run that checklist on the live place |
| **30-hero signature matrix** | | | | |
| 8 | 30 playable heroes, none a reskin of another | PARTIAL | `Heroes:380-408` asserts 30 and unique weapon+attack+element | Screen differences come from 6 swing styles, 4 ultimate branches, 13 weapon models and palette. `element` is never read by client code |
| 9 | Each hero has `weaponId` | DONE | `Heroes:16`; read at `BV:146` | None |
| 10 | Each hero has `attackStyle` (slash, cross_slash, stab, smash, kick, wave) | DONE | `Heroes:16`; `HSV:199-227` | None |
| 11 | Each hero has its own `slamStyle` | PARTIAL | `Heroes:16` (4 values) | No code reads it. Every slam is the same crater and ring |
| 12 | Each hero has its own `ultimateStyle` | PARTIAL | `Heroes:16`; `Squad:78-86` branches on `template` | `ultimateStyle` is unread. `wave` and `beam` draw identical cross + crescent |
| 13 | Each hero has `auraTier` | DONE | `Heroes:16`; `Aura:174` | None |
| 14 | 3-tone palette (dark, mid, bright core) | DONE | `Heroes:17`; `BV:97-100`, `HSV:188-194`, `Aura:40-55` | Ultimates use only `vfx.primary`/`accent`, no dark layer (`Squad:72-76`) |
| 15 | 12 elements (Flame to Void) | DONE | `Heroes:378` element list, all used | None |
| 16 | Idle/base aura per hero | DONE | `Aura:157-190` | None |
| **Weapons** | | | | |
| 17 | Free anime weapon meshes (katana, odachi, daggers, greatsword, scythe, spear, gauntlets, fan, bow, staff, chain, energy blade), never blocks | STUDIO-ONLY | `BV:146-151` loads `Assets.Weapons.<weaponId>` | Check all 12 models exist (plus `kicks`), are low-tri meshes and not blocks. A missing one falls back to katana |
| 18 | Clean weld; `Massless`, no collide/touch/query/shadow | DONE | `BV:84-92`, `BV:105-110` | None |
| 19 | `BladeGuard`/`BladeTip` (or fist/foot) attachments on every weapon | PARTIAL | `BV:95-96`; mounts `Theme.luau:237-242` | Code expects them; verify each model in Studio has them, or the trail is blank |
| 20 | Trails and arcs hug the weapon with zero gaps | STUDIO-ONLY | `BV:94-103` | Screenshot mid-swing at base and max speed. Kit arcs are placed from the HumanoidRootPart, not the blade (`HSV:199-209`) |
| 21 | Weapon scale grows with Blade upgrades | DONE | `BV:39-57`, `BV:67-77`, `BV:233-240` | Other players' weapons stay base size (`BV:162`) |
| **Move archetypes** | | | | |
| 22 | Slash: horizontal, diagonal, X-cross, twin-arc, spinning cleave | PARTIAL | `Theme.luau:288-289`; `HSV:211-215` | Only diagonal and X-cross |
| 23 | Stab: lunge, multi-thrust barrage, spear lance | PARTIAL | `HSV:218-219` | One burst of 3 streak particles for all |
| 24 | Smash: overhead crush, crater, ground pound | PARTIAL | `HSV:220-222` | Crater and ring only; no overhead motion |
| 25 | Kick: roundhouse arc, flurry, heel drop | PARTIAL | `HSV:223-226` | One foot ring and streak |
| 26 | Projectile: crescent wave, fireball volley, frost/lightning beam with arrowhead and hand flare | PARTIAL | `Theme.luau:290`; `HSV:216-217` | Crescent only. No fireball, beam, arrowhead or origin orb |
| 27 | Dash: afterimage trail, cleave line, vanish spark | PARTIAL | `Squad:78-79` | One stretched cone; no afterimage or spark |
| 28 | Domain: floor sigil, speedlines, sky tint, elemental aura | PARTIAL | `Squad:80-82` | Dome and helix only |
| **Auras** | | | | |
| 29 | Rare: subtle motes/rim | DONE | `Theme.luau:472` | None |
| 30 | Epic/Legendary: ground ring + rising streaks | DONE | `Theme.luau:473`, `:459-468` | None |
| 31 | Mythic/Secret: body + ground, spiral curved beams, pulsing Highlight | DONE | `Theme.luau:474`; `Aura:157-166`, `:277-283` | None |
| 32 | At most 12 Highlights | DONE | `Theme.luau:445`; `Aura:180-183` | Cap counts aura Highlights only; boss flash Highlight is extra |
| 33 | Auras on the playable hero and on hub base/farm plots | DONE | `Aura:194-222`, `:252`; `BasePlotsView.luau:106` | None |
| 34 | Separate Body and Ground attachments | DONE | `Aura:92-97` | None |
| 35 | V-shaped transparency, no flicker | DONE | `Theme.luau:436-438`, `:452` | None |
| 36 | `FacingCameraWorldUp` rising streaks | DONE | `Theme.luau:464-468` | None |
| 37 | Lean Rate x Lifetime | DONE | `Theme.luau:453-468` | None |
| **Slash layers and other VFX construction** | | | | |
| 38 | Curved Beams (`CurveSize = d*2/3`, width to 0, one pivot under 180 deg) | MISSING | only Beams are aura, guide and summon (`Aura:63-80`) | Swings are tinted kit meshes. Add a beam arc |
| 39 | Guard-to-tip weapon Trail | DONE | `BV:94-103`, `:174-184` | None |
| 40 | `VelocityPerpendicular` slash emitters at `Speed = 0.01` | MISSING | `Theme.luau:459-463` uses it for the aura ring only | Add to the slash template |
| 41 | High-drag (5 to 10) sparks/debris | PARTIAL | `CFX:351-366`, `Theme.luau:337` | Only on crit and boss hits, not on swings |
| 42 | Stab/kick: `VelocityParallel` streaks with `Squash` | PARTIAL | `CFX:190-209` | No `Squash` |
| 43 | Stab/kick: stacked shockwave rings, wind-cone mesh, 0.05 to 0.12 s starburst flash | PARTIAL | `HSV:223-226` (one ring, kick only) | No stacking, cone or starburst |
| 44 | Raycast-grounded pooled rock crater, no collision | DONE | `CFX:74-112`, `:216-227`, `:306-315` | None |
| 45 | Flat ground shock ring just above ground | DONE | `CFX:131-166`, `:317-334` | Built as a mesh part, not a `VelocityPerpendicular` particle; same effect |
| 46 | Expanding wind mesh and `Disc` dust ring (`LightEmission = 0`) | MISSING | none (`CFX` has a dark second ring only) | Add both to the smash |
| 47 | Waves/beams: 3D head, origin orb, flash, orbiting sub-effects | MISSING | `HSV:216-217` draws one crescent | Build the wave/beam template |
| 48 | White/pale 4x4 or 8x8 flipbooks, `OneShot`, `Clear` + `Emit(1)`, tinted | MISSING | no `Flipbook` or VFX `Texture` in `src/` | Source sheets; all combat particles use the default texture |
| 49 | Dark `LightEmission 0` under bright `1` | PARTIAL | `CFX:168-209`; `HSV:171-173` | Cut bursts (`Fx.luau:117-128`), ultimates and auras have no dark layer |
| 50 | `ZOffset` 1 to 2 on body sparks; 0.001 to 0.05 steps between slash layers | PARTIAL | `CFX:181`, `Theme.luau:339` | Sparks done; no slash-layer offsets |
| 51 | Random 0 to 360 rotation on hits | PARTIAL | `CFX:180` | Sparks only; meshes and cut bursts repeat the same pose |
| 52 | Readable in bright daylight | STUDIO-ONLY | `CFX:3` | Screenshot in daylight |
| **Animation and hit-feel** | | | | |
| 53 | Attack/slam/ultimate/idle animations per weapon archetype (`generate_animation`) | MISSING | no `LoadAnimation` in `src/`; swing is a grip tilt (`BV:172-185`) plus torso offsets (`PlayerAnim.luau:119-146`) | The arm never swings. Make per-archetype clips |
| 54 | `Charge`/`SwingStart`/`Impact`/`SwingEnd` markers drive VFX, trail, sound, shake via `GetMarkerReachedSignal` | MISSING | VFX fire from `LaneView.luau:1166` `swingEvent` | Needs row 53 first |
| 55 | Anticipation 0.08 to 0.15 s with energy gather / weapon glint | PARTIAL | `PlayerAnim.luau:34-37` (0.11 s lean) | No gather or glint VFX |
| 56 | Hitstop 0.04 to 0.08 s on crits, slams, boss weak point, ultimates; freeze anim and VFX | PARTIAL | `Theme.luau:306-309`; `CFX:255-280` | Freezes Animator tracks only; the procedural blade tilt and VFX keep moving. "Boss" hitstop fires on every boss swing (`LaneView.luau:1170-1173`, `Fx.luau:491-493`), not the weak point. `MathUtil.logHitstop` is never called |
| 57 | Impact frames: black then white `ColorCorrection`, 1 to 3 frames, always restored | DONE | `Theme.luau:311-314`; `CFX:283-304` | Black frame also sets Brightness -0.3 |
| 58 | Impact frames only for heavy slam, boss weak point, Mythic+ ultimate | PARTIAL | `CFX:373-385`; `Squad:67-68` | Every ultimate flashes, Rare included; weak point never does |
| 59 | Impact frames: `Highlight` pop and radial speedlines | MISSING | none | Add |
| 60 | Impact frames gated by reduced motion and a Settings toggle | PARTIAL | `CFX:42-44`, `:284` | Shares the Camera shake toggle; no own toggle |
| 61 | Rotation-only shake in `BindToRenderStep`, non-drifting, auto-decay | DONE | `Camera.luau:43-50`, `:145`, `:184` | None |
| 62 | Slam attack with heavy impact (all the slam VFX above depend on it) | PARTIAL | server `src/server/Combat.luau:177`; client `CombatFx.slam` only via `LaneView.luau:744` | **The client never fires `Slam`** (no button, no key), though `Ftue.luau:179` tells players to slam. Wire Jump-in-air to the remote |
| **VFX runtime** | | | | |
| 63 | Templates in `Assets.VFX`: SlashArc, CrossSlash, StabThrust, HeavySmash, KickBarrage, WaveProjectile, DashBlink, DomainField, HitSpark, CraterRock, BodyAura, GroundAura | PARTIAL | `Theme.luau:276-284` (kit meshes `M1_01` to `M1_10`) | Named archetypes don't exist; sparks, rocks and auras are built in code |
| 64 | Pool every part, beam, mesh, emitter, rock; park by CFrame | DONE | `Pools.luau:1-58`; `HSV:236-243`, `CFX:400-402`, `Aura:146` | None |
| 65 | Zero `Instance.new`/`Destroy` in combat loops | DONE | all creation is in pool builders; `BV:123-130` destroys only on hero change | Swings still allocate small tables (`HSV:152`, `:176`) |
| 66 | Tint/scale pooled templates from each hero's VFX profile | DONE | `HSV:199-227` | None |
| 67 | Low Graphics strips debris, crater rocks, secondary beams, others' auras | PARTIAL | `CFX:37-39`, `Fx.luau:498`, `Aura:227` | Default setting is `"auto"`; combat VFX test `== true`, so phones get full debris while auras go low. Use `ZoneLighting.isLow` everywhere |
| 68 | Strip every script/remote from imported packs; `script_grep` = 0 | STUDIO-ONLY | `HSV:65-67` clears VFX children; `BV:80` clones weapons as-is | Run `script_grep` over `Assets.Weapons` and `Assets.VFX` and record it |
| 69 | Verified texture ids for flipbook, slash, spark, smoke, shockwave, beam (0 blocked) | MISSING | none in `src/` | Source and list them |
| 70 | Normalise weapon/VFX pivots and scales | STUDIO-ONLY | `BV:61-63` assumes tip +Z, edge +X; `Theme.luau:275` calls orient a guess | Check each kit and weapon orientation |
| 71 | Trail wired on hero morph; hero stays upright (`Massless`, no collide, `FallingDown` off) | DONE | `BV:214-222`; `HeroMorph.luau:26-32`, `:170-171`; `PlayerAnim.luau:210-216` | None |
| **Audio** | | | | |
| 72 | Per-archetype whoosh/stab/smash/kick/beam SFX in `Sounds` | MISSING | one `katana_swing` for every weapon (`BV:204`) | Add cues per `attackStyle`. The `slam` cue is defined but never played |
| 73 | SFX on the same impact markers as VFX | MISSING | `BV:201-205` | Needs row 54 |
| **Gates, performance, reports** | | | | |
| 74 | `rojo build` exit 0 | DONE | run for this audit: built | None |
| 75 | `selene src` 0 errors | DONE | run for this audit: 0 errors, 0 warnings | None |
| 76 | No legacy `wait`/`spawn`/`delay` | DONE | grep run for this audit: 0 matches outside ProfileStore | None |
| 77 | Studio `script_grep` backdoor scan, `SELFTEST OK`, 0 console/asset/audio errors | STUDIO-ONLY | `src/server/SelfTest.server.luau` | Play once and read Output |
| 78 | Playtest every archetype and a Mythic/Secret aura, at base and max Swing Speed | STUDIO-ONLY | none recorded | Check detach, clipping, trail gaps, crater grounding, flash restore, camera drift |
| 79 | Screenshots, phone and desktop: swing, stab, smash, kick, ultimate, plot auras, daylight | STUDIO-ONLY | none in `docs/` | Capture and critique |
| 80 | Frame time at most 16.67 ms | STUDIO-ONLY | `docs/ship-readiness.md:28-42` (p95 17.8 ms, desktop, before these VFX) | Re-measure with VFX, on a phone |
| 81 | At most 300 lane draw calls | STUDIO-ONLY | budget `docs/gdd/15-optimization.md:15` | Measure |
| 82 | At most 40 active emitters | PARTIAL | `Theme.luau:354`, `:444`; `HSV:84-93` | No global cap. Aura (16) is capped alone, and 34 `HSV` emitters stay `Enabled` at Rate 0. Set `Enabled = false` and count live |
| 83 | At most 200k triangles, 800 MB client memory, flat | STUDIO-ONLY | memory budget `docs/gdd/15-optimization.md:14` | Measure in MicroProfiler / dev console |
| 84 | 0 new instances over 300 cuts + 10 ultimates; Low Graphics verified | STUDIO-ONLY | rows 65 and 67 | Count instances before and after |
| 85 | Fix and re-verify until all gates pass | MISSING | no gate record for this prompt | Do after rows 77 to 84 |
| 86 | Declutter staging objects | STUDIO-ONLY | none | Look in Workspace/ReplicatedStorage for staging leftovers |
| 87 | VFX & Weapon Completion Report (30-hero table, perf numbers, critique) | MISSING | no such file in `docs/` | Write it after Wave 4 |

## Top 10 gaps by player impact

1. **Players can't slam** (row 62). The hint tells them to, and nothing sends it.
2. **No attack animations** (row 53). The blade tilts but the arm does not swing, so punches, kicks, stabs and slashes look alike.
3. **Heroes feel like recolours** (rows 8, 11, 12, 22 to 28). Six swing effects, shared ultimates for wave and beam heroes, one slam.
4. **Flat particles** (rows 48, 69, 38, 40). No flipbooks, textures or slash beams, so hits lack the anime look.
5. **One swing sound for every weapon** (row 72), and no slam sound.
6. **Phones get the heavy effects** (row 67) because `"auto"` Low Graphics is ignored by combat VFX.
7. **Hit-feel fires at the wrong moments** (rows 56, 58). Every boss swing hitstops, every ultimate flashes, the weak point gets nothing special.
8. **Waves, beams, dashes and domains are thin** (rows 26 to 28, 47).
9. **Hitstop is barely visible** (row 56): the blade and VFX keep moving during the freeze.
10. **Nothing is verified on screen** (rows 20, 78 to 81): weapon fit, trail gaps, daylight readability and frame time are unknown.
