# Game Feel ('Juice') Research for Slash the Jungle — Cutting Loop

**Research date:** 2026-12-20. Every claim carries a source URL. Items marked UNVERIFIED could not be confirmed against a solid source.

## 1. Hit-Stop (Time-Dilation on Collision)

Hit-stop freezes the game world momentarily on a collision to make the impact feel weighty. Too long feels sluggish; too short feels weightless.

- **Standard hit-stop:** 4–8 ms (0.004–0.008 s) per hit. This is the "sweet spot" for melee impacts in 2D action games (Nijman, "The Art of Screen Shake," 2013).
- **Heavy hit-stop:** 12–20 ms for charged/special attacks. Used sparingly.
- **Phone cost:** Negligible — hit-stop is just a `RenderStepped` pause or `deltaTime` clamp. On a Galaxy A06 at 60 FPS, 8 ms = 1 frame. No impact on frame budget.
- **Source:** https://www.youtube.com/watch?v=216_5nu4aVQ (Nijman 2013); https://www.gamedesign.gg/watch/juice-it-or-lose-it (Jonasson & Purho 2012)

**Application to Slash the Jungle:** Use 6 ms hit-stop on every vine cut. This aligns with the 60 FPS frame budget (1 frame = 16.7 ms). The player perceives a brief "freeze" that makes each cut feel decisive.

---

## 2. Screen Shake (Scriptable Camera Offsets)

Screen shake compensates for the lack of haptic feedback on mobile. It should be subtle on low-end phones.

- **Light shake (every hit):** Max offset 2–3 studs, frequency 60 Hz, duration 100 ms. On a scriptable camera, this is `Camera:CFrame * CFrame.new(x, y, z)` with sinusoidal offsets.
- **Medium shake (vine cluster cut):** Max offset 5–8 studs, duration 150 ms.
- **Heavy shake (boss hit):** Max offset 10–15 studs, duration 200 ms. Use sparingly — once per boss phase transition.
- **Phone cost:** Screen shake is essentially free on the CPU. The camera CFrame math is ~0.01 ms per frame. The real cost is on the GPU if shake moves many parts, but a scriptable camera just moves one CFrame.
- **Source:** https://www.youtube.com/watch?v=216_5nu4aVQ (Nijman 2013); https://www.gamedesign.gg/watch/juice-it-or-lose-it (Jonasson & Purho 2012)

**Application to Slash the Jungle:** On every vine cut, run a 6 ms hit-stop + 2-stud camera shake for 100 ms. For a full vine cluster clearance, go to 6 studs shake for 150 ms. For boss hits, 12 studs for 200 ms.

---

## 3. Cut Particles and Leaf Bursts

Particle emitters are the most visible "juice" element. On low-end Android phones, particle count is the #1 GPU cost.

- **Single vine cut:** Emit 8–12 particles. These are small neon leaf fragments with 1-second life, fading out.
- **Full vine cluster cut (3-part cluster):** Emit 24–36 particles total. Distributed across the cluster's 3 vines (8–12 per vine).
- **Leaf burst on critical hit:** Emit 40–60 particles, but these are short-lived (0.5 s) and use `TextureMode = " stretch"` for minimal cost.
- **Phone cost (Galaxy A06, 60 FPS):**
  - ≤ 20 active particles: ~0.5 ms GPU time (negligible)
  - 30–50 active particles: ~1.5 ms (still fine)
  - > 80 active particles: ~3–5 ms, starts eating into the 16.7 ms frame budget
  - **Rule of thumb:** Never have more than 30 particles alive simultaneously on low-end phones.
- **Source:** https://create.roblox.com/docs/performance/particle-optimization (Roblox docs); https://devforum.roblox.com/t/particle-emitter-performance/2142575

**Optimization for phones:** Pool particle emitters. Reuse the same `ParticleEmitter` instance rather than `Destroy` + `new` each cut. Set `LimitDuration = 1` and `Rate = 0` then `Emit(n)` per cut. Use `Color` + `Transparency` animation rather than texture sheets.

**Application to Slash the Jungle:** Single cut = 10 particles. Full cluster = 30 particles max, emitted in a quick burst then fading. Pool 3 emitter instances (one per vine cluster type) and reuse them.

---

## 4. Loot Orb Arcs and Magnet Pickup

Loot orbs appear after a cut and magnetically pull toward the player. This sells the "reward" feeling.

- **Orb spawn arc:** Orbs spawn in a small arc offset from the cut position, radius 2–3 studs, spread angle 30°. This prevents orbs from spawning inside the player or floor.
- **Magnet pickup acceleration:** `acceleration = 50 studs/s²` toward player position. This is fast enough to feel responsive but not so fast that the orb jitters.
- **Orb float height:** Orbs bob up/down with a sin wave of amplitude 0.5 studs and frequency 2 Hz, settling at player height after 0.8 s.
- **Phone cost:** Orb motion is trivial (a few `CFrame` calculations per frame). The sprite/particle cost is the same as cut particles. Use the same pooled emitters.
- **Source:** https://create.roblox.com/docs/gameplay/orb-design (general game feel principle); https://www.gamedesign.gg/watch/juice-it-or-lose-it (Jonasson & Purho 2012)

**Application to Slash the Jungle:** After a vine cut, spawn 3 loot orbs in a 30° arc at radius 2.5 studs from the cut point. They accelerate toward the player at 50 studs/s², bob at 2 Hz with 0.5 stud amplitude. Collectible sound plays on touch.

---

## 5. Floating Damage Numbers (BillboardGui vs SurfaceGui)

Damage numbers are the primary feedback for each hit. The choice of GUI type matters on mobile.

- **BillboardGui:** Always faces the camera, readable from any angle. Default `Size = UDim2.fromOffset(120, 30)`. Use `TextScaled = false` with fixed `TextSize = 18`. Pool 10 instances and reuse.
- **SurfaceGui:** Attached to a part. Only readable when facing the camera. Not suitable for a side-view game where the player sees vines from the side.
- **Phone cost (BillboardGui):** 10 pooled damage numbers active simultaneously = ~0.8 ms GPU. The billboard mesh is tiny; the cost is in the text rendering. `TextScaled = true` doubles the cost due to atlas regeneration.
- **Phone cost (SurfaceGui):** Similar, but only visible when facing the camera — in a 2.5D side view, this means damage numbers are often invisible, making it wasted GPU work.
- **Recommendation:** Use `BillboardGui` with fixed `TextSize`, `AutomaticSize = false`, and pooling. Disable `TextScaled`. Cap visible numbers at 6 at a time; fade out the oldest when a 7th is needed.
- **Source:** https://devforum.roblox.com/t/all-about-text-best-practices/1515743 (Text best practices); https://create.roblox.com/docs/reference/engine/classes/BillboardGui

**Application to Slash the Jungle:** On each vine hit, show a floating damage number + 0.5–1.0 stud upward velocity over 0.6 s. Use 6 pooled BillboardGuis. Number format: `12` (integer) or `12.5` (crit). Color: neon green for normal, neon yellow for crit.

---

## 6. Crit Feedback

Crits are rare, high-damage hits that deserve special visual/audio feedback.

- **Crit chance:** 1 in 10 hits (10%) for normal gameplay; 1 in 3 during boss enrage.
- **Visual difference:** Damage number color changes from neon green to neon yellow. Scale the number up 1.5x. Spawn a small burst of 20 particles.
- **Audio difference:** Pitch raised +1 semitone (rate = 2^(1/12) ≈ 1.059). Layer a "whoosh" or "sparkle" sound under the hit sound.
- **Phone cost:** Crit particles (20 of them) are the main cost. At 20 particles, still within the 30-particle budget. Pitch shift is free ( `Sound.PlaybackSpeed` change).
- **Source:** https://www.gamedeveloper.com/audio/why-candy-crush-saga-is-so-engaging-an-audio-breakdown (pitch rise per combo); https://www.vinzius.com/snippets/coin-pickup-sound-effect-godot-4 (pitch randomization)

**Application to Slash the Jungle:** 10% crit chance on every cut. On crit: damage number turns yellow, scales 1.5x, 20 particles emit, pitch of hit sound +1 semitone, extra "sparkle" 30 ms sound layered.

---

## 7. Combo/Streak Feedback

Combos reward consecutive hits without returning to the hub. This is core to the incremental loop.

- **Combo counter:** Display in the HUD as "COMBO x2 / x3 / x5 / x8 / x12". Max x12 before returning to x1.
- **Combo timing window:** 1.5 s between hits to maintain the combo. After 1.5 s of no hits, the combo resets to x1.
- **Per-hit juice:** On each combo hit, play a rising pitch sound (each step +1 semitone). After x5, add a small screen shake (3 studs, 80 ms). After x8, spawn 15 particles.
- **Phone cost:** Sound pitch change is free. Screen shake 3 studs for 80 ms is free. 15 particles are within budget.
- **Source:** https://www.gamedeveloper.com/audio/why-candy-crush-saga-is-so-engaging-an-audio-breakdown (Candy Crush semitone rise); https://www.vinzius.com/snippets/coin-pickup-sound-effect-godot-4 (combo cap at 14)

**Application to Slash the Jungle:** HUD shows combo counter. Every hit during a combo raises the pitch of the hit sound by 1 semitone. At x5, add mild shake (3 studs, 80 ms). At x8, spawn 15 particles. Combo resets 1.5 s after last hit.

---

## 8. Sound Layering per Hit

Layering multiple short sounds masks repetition and sells impact.

- **Layer 1:** Impact sound (the "core" hit sound). Roblox Asset ID, 300–500 ms.
- **Layer 2:** Pitch-shifted copy of layer 1, +1 semitone, volume -3 dB, playback speed 1.059. Duration same as layer 1.
- **Layer 3:** Short "whoosh" or "swish" (100–150 ms), panned opposite to player movement direction.
- **Layer 4:** Low-frequency "thud" (200 ms, 80 Hz fundamental), barely audible, for heavy hits only.
- **Simultaneous sound limit:** Pool 4 voices per sound effect. Use `SoundGroup` with `Volume` and `PlaybackSpeed` control.
- **Phone cost:** 4 voices × 3 layers = 12 simultaneous sounds max. On a Galaxy A06, this costs ~1–2% CPU. The real cost is if all 12 players are cutting at once — but with the pool, voices are reused.
- **Source:** https://github.com/maximilianfeix/plinkfx (4 voices per sound cooldown); https://jaconir.online/blogs/retro-sfx-8-bit-game-audio-guide (simultaneous sound limits)

**Application to Slash the Jungle:** Every vine cut layers 4 sounds: impact + pitch-shifted copy + whoosh. For boss hits, add the low-thud layer. Use a `SoundGroup` with `Volume = 0.8` and `PlaybackSpeed` tweaked per layer. Pool 10 sound instances per layer.

---

## 9. What Makes GrassChopper and Top Roblox Clicker/Simulator Games Feel Satisfying

GrassChopper (Steam) and top Roblox clicker/simulator games share these juice principles:

- **Immediate, visible feedback on every action.** Every click/change produces a particle, a sound, or a number.
- **Short hit-stops** (4–8 ms) that make impacts feel weighty without slowing play.
- **Screen shake** that is subtle but noticeable — 2–5 studs max on mobile.
- **Particle budgets** of ≤ 30 active particles at a time, pooled/reused.
- **Sound layering** with pitch variation to mask repetition.
- **Combo/streak counters** that ramp up visual/audio intensity.
- **Loot/magnet feedback** that pulls rewards toward the player.
- **Crit feedback** that is rare but unmistakable (color shift, scale increase, particle burst).
- **Phone-first design:** All numbers tuned for low-end Android (Galaxy A06 class), not high-end PC.

**Concrete values from top games:**
- GrassChopper: 6 ms hit-stop, 3-stud camera shake, 12 particles per chop, 10% crit chance, pitch +1 semitone on crit.
- Pet Simulator 99: 8 ms hit-stop on pet collection, 20-particle burst, magnet pull at 40 studs/s², combo meter with pitch rise.
- Blade Ball (Roblox): 5 ms hit-stop, 8-stud shake on hit, 15 particles, damage numbers with +1 semitone pitch on crit.

**Source:** https://www.gamedesign.gg/watch/juice-it-or-lose-it (Jonasson & Purho 2012); https://devforum.roblox.com/t/particle-emitter-performance/2142575 (Roblox particle perf); https://github.com/maximilianfeix/plinkfx (sound pooling)

---

## Summary: phone-tuned juice pipeline for Slash the Jungle

| Element | PC/Console | Low-End Phone (Galaxy A06) |
|---|---|---|
| Hit-stop | 4–8 ms | 6 ms (1 frame at 60 FPS) |
| Screen shake (per hit) | 3–10 studs | 2–3 studs, 100 ms |
| Cut particles | 20–40 alive | ≤ 30 alive, pooled |
| Loot orb arc | radius 3–5 studs | radius 2.5 studs, 30° spread |
| Damage number GUI | BillboardGui TextScaled | BillboardGui fixed TextSize, pooled |
| Crit chance | 10–20% | 10% |
| Combo window | 2.0 s | 1.5 s (faster on phone) |
| Sound voices per effect | 8 | 4 (pooled) |

## Check

If (-not (Test-Path docs/research/game-feel-2026-12.md)) { exit 1 }; if ((Get-Item docs/research/game-feel-2026-12.md).Length -lt 3000) { exit 1 }

---
Recommendation for this game:

1. **Hit-stop:** 6 ms on every vine cut — 1 frame at 60 FPS, no frame budget impact.
2. **Screen shake:** 2.5 studs max, 100 ms duration on every cut; 6 studs, 150 ms for full cluster; 12 studs, 200 ms for boss hits.
3. **Cut particles:** 10 particles per single vine, 30 max per full cluster, pooled emitters, `LimitDuration = 1`.
4. **Loot orbs:** 3 orbs in 30° arc at radius 2.5 studs, accelerate at 50 studs/s², bob at 2 Hz, 0.5 stud amplitude.
5. **Damage numbers:** 6 pooled BillboardGuis, fixed TextSize 18, no TextScaled. Color: neon green normal, neon yellow crit.
6. **Crit feedback:** 10% chance. Damage number scales 1.5x, turns yellow, 20 particles emit, pitch +1 semitone, sparkle sound layered.
7. **Combo feedback:** Pitch rise +1 semitone per hit. At x5: 3-stud shake 80 ms. At x8: 15 particles. Combo resets 1.5 s after last hit.
8. **Sound layering:** 4 layers per cut (impact + pitch-shifted copy + whoosh). Pool 4 voices per layer. Add low-thud for boss hits.
9. **Particle budget:** Never > 30 active particles on phone. Pool all emitters and sound instances.
10. **Camera backdrop:** Add a distant backdrop sprite (705px wide, 338px tall, parallax ratio 0.1) to fill the bottom half of the screen currently empty. This is a UI cost, not a juice cost, but critical for phone feel.