# Style contract (visual and audio language), 2026-12-23

Every visual or audio change follows this page. Colours here are the existing tokens (`src/client/Style.luau`, `src/client/Theme.luau`, `src/shared/Config/Zones.luau`); do not invent new palettes. Numbers go in the module's own `LAYOUT`/`TOKENS` table or in Theme/Style, never inline.

## 1. Baseline audit (what is wrong now)
| Scene | Defect |
|---|---|
| Summon ceremony | A text-only card ("Yuki Frostbow / Rare / +1 ★") pops with one Back tween over a dimmed window. No anticipation, light, hero model or rarity escalation. Weakest moment in the game. |
| Summon panel | Odds are a plain text list that runs off the bottom; flat buttons; no hero art. |
| Offer card | Keep Loot offer draws on top of an open window (Summon); it should wait until no window is open (`HubMenu.whenClear`). |
| Shop / Upgrades | Same flat dark boxes; no depth, no purchase feedback beyond the number changing. |
| Companions | Blocky cube-head chibi beside a smooth Roblox avatar; no contact shadow; reads pasted-on. |
| World | Lane ground, hub and the 3 parallax layers are separate flat strips; hills and mountains are untextured primitives; the horizon is a hard line. |
| Unlocks | New zone / tier / hero has no banner. |

## 2. Look
- **Mood:** warm late-afternoon jungle (zone 1 `clockTime` 15.6, warm `tintColor`), saturated but not neon. Zone 2+ keeps its own `Zones.lighting` row.
- **Value separation:** foreground lane brightest and most saturated; each parallax layer behind is lighter, less saturated and closer to `atmoColor`, so the far layer melts into the sky. No layer is darker than the one in front of it.
- **Ground-to-horizon rule:** no visible strip edge from the camera at any zoom. Every ground or backdrop part either runs past the camera frustum or tucks behind a silhouette (bush row, hill) in front of it. No two parts share a visible face (LESSONS 2026-12-20).
- **Materials:** Grass / Ground / Wood / Slate / Fabric with the zone colours. Neon only for gameplay signals (vine tips, rarity glow, portal). `CastShadow` only on the player, heroes and the boss.

## 3. UI language
- **Cards:** `Style.colors.card` on `panel`, 16 px panel radius / 10 px control radius, 2 px `UIStroke` in `stroke`, a subtle top-to-bottom `UIGradient` (top 8% lighter). Rarity cards replace the stroke with the rarity colour.
- **Buttons:** primary `primary` (leaf), secondary `secondary` (bark), danger `danger`. Press: scale 0.94 in 0.07 s Quad (`Style` already has it); release: Back Out 0.15 s.
- **Type:** `Theme.fonts.title` for headings, at least 16 px; numbers that change roll up over 0.3 s.
- **Layout:** HUD in the top 40%, touch targets at least 44 px, `ScreenInsets.CoreUISafeInsets`, at most 2 custom combat buttons plus Jump (CLAUDE.md). Only one window open at a time; offers wait for windows to close.

## 4. Motion
- UI pop: Back Out 0.25 s. Fades: Quad Out 0.2 s. Celebration bounce: Elastic only for the final reveal, at most 0.6 s.
- Follow and camera: exponential smoothing (rate tokens in Theme), never a hard snap.
- Shake, flash and punch obey `Settings.shake` and `GuiService.ReducedMotionEnabled` (`Fx.motionAllowed`).

## 5. Rarity ladder (visual + audio), honest escalation
| Rarity | Colour (`Theme.colors.rarity`) | Ceremony | Cue |
|---|---|---|---|
| Rare | `#3B82F6` blue | card pop, small burst | `summon_rare` |
| Epic | `#A855F7` purple | + light pillar, ring | `summon_epic` |
| Legendary | `#F5B700` gold | + god rays, flash, short hit-stop | `summon_legendary` |
| Mythic | `#EF4444` red | + screen punch, double ring | `summon_mythic` |
| Secret | prismatic `#E9F6FF` | + full-screen flash, longest hold | `summon_secret` |

- The ceremony escalates **only to the rolled rarity**, known before it starts. No tease of a higher tier, no fake near-miss, no downgrade animation (GDD 18, PolicyService).
- Tap anywhere skips to the final card. The "skip reveals below" setting and the Skip Animations pass are honoured.
- ×10: a grid of 10 cards that flip in order; any Epic+ card gets its own spotlight beat after the grid.

## 6. Audio mix
- Buses in `src/shared/Config/Sounds.luau` (SFX, UI, Music). Ceremony cues fire on the beat they belong to (charge on anticipation, rarity cue on the flash), not all at once.
- Music ducks under a Legendary+ reveal (tween 0.2 s down, 0.6 s back up).
- Every id is an official Roblox, ProSoundEffects or APM upload and must load (AudioPlayer `IsReady`).

## 7. Budgets (do not regress)
Phone (Galaxy A06 705x338): render CPU within 2x the desktop number in `docs/ship-readiness.md`; no `Instance.new`/`Destroy` in per-frame code (use `src/client/Pools.luau`); ceremony effects are pooled or built once and reused.
