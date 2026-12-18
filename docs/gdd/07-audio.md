# 07 · Audio

Part of the [GDD master](00-master.md). Source: `docs/research/sfx-2026-12.md`.

## What the research says (and the line we keep)

- Win sounds carry much of the effect: in Dixon et al. (2010), losses dressed with win sounds produced skin-conductance responses as large as real wins, and replacing those sounds with loss sounds shrank the response.
- Sound is the cheapest large gain in game feel (Jonasson & Purho, "Juice it or lose it", 2012).
- Combos rise in pitch: Candy Crush raises each extra cleared row by one semitone.
- **Our line:** sounds celebrate only what really happened. No "almost a Secret" teaser on paid summons, and no win fanfare on a loss. A summon reveal escalates only up to the rarity actually rolled.

## Mixing rules (numbers from the research)

| Rule | Value | Source in report |
|---|---|---|
| Pickup length | 60–150 ms | retro SFX guide; a measured coin cue is 0.1 s |
| Combo pitch | `PlaybackSpeed = 2^(n/12)` (+1 semitone per step), up to 12 steps, reset after 1.2 s without a pickup | plinkfx; Godot coin example (14-step cap, 1.2 s reset) |
| Variation for repeated sounds | 3–5 variants, pitch ±5%, volume ±2 dB | Soundi; customarcade |
| No variation for rare sounds | level-up, boss kill, Secret: identical every time (recognition) | customarcade |
| Voices | 4 pooled Sound instances per sound, 30 ms minimum between replays | plinkfx |
| Phone speakers | cut below ~200 Hz on SFX; important content between 300 Hz and 5 kHz; avoid harsh 4–5 kHz peaks | mobile mixing guides |
| Loudness | about −16 to −18 LUFS on mobile | Aalto thesis |
| Ducking | music −10 dB by tweening the music SoundGroup's `Volume` (0.1 s down, 1 s back; no `CompressorSoundEffect`, whose `Attack` minimum is 0.1 s), during reveals and boss kills | ducking guides |

The LUFS target and the 200 Hz cut apply to sounds we upload ourselves. Creator Store library sounds cannot be re-mastered in Studio, so they are balanced only with `Sound.Volume` and SoundGroup volumes.

## Sound list by moment (assets: Roblox Creator Store sound library only, plus our own uploads; never another uploader's asset)

| Moment | Sound | Behaviour |
|---|---|---|
| Vine cut | short leafy "shk" | 4 variants, pitch ±5%; plays at most once every 30 ms |
| Coin pickup | bright 80 ms blip | combo pitch +1 semitone per pickup, up to 12 |
| Bank | coin cascade + "ka-ching", ~0.8 s | pitch from bag size: 3 tiers |
| Upgrade bought | rising 3-note chime | the 5th level (cut width +1) adds a "whoosh" layer |
| Spore 50% / 30% | soft heartbeat, then a faster heartbeat | stops on banking |
| Thorn wave warning | rumble 0.8 s before | matches the visual warning |
| Slam | low impact + debris | camera hit-stop 40 ms **[TUNE]** |
| Boss weak point hit | metallic "tang" | |
| Boss kill | big impact + fanfare (identical every time) | music ducked |
| Summon | charge-up, then a reveal by rarity: Rare chime → Epic chime+sparkle → Legendary choir hit → Mythic choir + bass drop → Secret: silence for 0.5 s, then a full fanfare | escalates only to the rolled rarity |
| Shiny | extra glitter layer on top of the reveal | |
| Server announcement (≥ 1 in 1M) | gong for everyone in the server | at most 1 per 10 s |
| Mega-Pod event start | horn | |
| Purchase complete | coin chime | |
| UI tap | soft click | 2 variants |

## Implementation

- Sounds parented to `SoundService` for 2D UI and reward sounds, and to the character's root part for 3D cut sounds. SoundGroups: Music, SFX, UI (volume sliders in Settings).
- Pool Sound instances; never create one per play.
- Legacy `Sound` objects are still supported; the new AudioPlayer/Wire API is optional in V1 (the "Sounds Use Wiring" beta rebuilds Sounds on it without migration).
