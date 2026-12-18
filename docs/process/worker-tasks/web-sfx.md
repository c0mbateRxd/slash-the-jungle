# Meta role=chore size=small
# Goal
Web research, today is 2026-12-18. Write report.md (max 1000 words), source URL for every claim/number, mark UNVERIFIED items.
1. Research on reward sounds and player motivation: slot machine/casino sound studies (e.g. Dixon et al. 2014 "winning" sounds, losses-disguised-as-wins), game-feel/juice talks (Vlambeer "Art of Screenshake", Jonasson & Purho "Juice it or lose it"), pitch-rising combo sounds (Peggle, Candy Crush cascades), coin pickup sound design, level-up fanfares, Genshin Impact / gacha pull reveal audio escalation by rarity, Pet Simulator 99 / Sol's RNG / Grow a Garden rare-roll sounds and global-announcement sounds.
2. Concrete sound design rules with numbers: pickup sound length (ms), pitch step per combo (semitones), max simultaneous sounds, volume ducking, variation (random pitch +-5%) to avoid fatigue, frequency ranges that cut through on phone speakers.
3. Roblox audio: what sounds a creator may legally use after the 2022 audio privacy change (Roblox-owned/licensed library, Creator Store sound effects, APM/Monstercat), how to find them (Creator Store search), SoundService/SoundGroup, Sound.PlaybackSpeed for pitch, limits on sound instances, mobile audio performance tips, and any 2025-2026 audio API changes (AudioPlayer/AudioEmitter new audio API).
# Files
report.md
# Check
if (-not (Test-Path report.md)) { exit 1 }
