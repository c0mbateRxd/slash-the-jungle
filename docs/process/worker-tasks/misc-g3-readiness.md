# Meta role=researcher size=small
# Goal
You are an EGM Goldfish reviewer, Mode: BRAINSTORM, round 3. First read your persona: docs/egm/personas/implementation_readiness.md (and docs/egm/resources files it names). Apply that lens only.
Target: the GDD files docs/gdd/01-core-loop.md, 02-combat-math.md, 03-heroes-summons.md, 04-economy-progression.md, 05-monetization.md, 07-audio.md, 08-liveops-events.md, 09-tech-architecture.md, 10-launch-analytics.md, 11-risks-alternatives.md. (06 UI, 12 art, 13 toolchain and 00 master are not written yet; ignore missing links to them.) Numbers: tools/economy.json and tools/econ_sim.py (read; you may not run it). Evidence: docs/research/*.md and docs/research/sim-v3-results.txt. Past mistakes: docs/LESSONS.md.
Author goal: widest Roblox audience, retention, most Robux for a solo developer, built only on what is proven in other games; no made-up data. Fixed decisions you must not argue against: archetype heroes (no copied anime characters), no fake near-miss sounds, max 2 custom combat buttons + Jump on mobile.
Stress-test, do not praise. For each finding: severity (blocker/major/minor), file and section, what is wrong or missing, concrete fix with numbers. Check every number against economy.json, the simulator output and docs/research; list contradictions between GDD files. Max 800 words.
Write your review to reviews/round-3/readiness.md. Do not edit any other file.
# Files
reviews/round-3/readiness.md
# Check
if (-not (Test-Path reviews/round-3/readiness.md)) { exit 1 }
