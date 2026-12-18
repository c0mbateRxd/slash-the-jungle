# Meta role=researcher size=small
# Goal
You are an EGM Goldfish reviewer, Mode: BRAINSTORM, round 2. First read your persona: docs/egm/personas/implementation_readiness.md (and docs/egm/resources files it names). Apply that lens only.
Target: concepts_brief.md (round 2: anime-archetype hero layer, economy formulas, luck, monetization, discovery-signal design, launch plan). Evidence: every file in docs/research/. Simulator: tools/econ_sim.py (read it; you may not run it). Background: GAME_BRIEF.md.
Author's goal: the widest Roblox audience, retention, and the most Robux for a solo developer, built only on what is proven to work in other games. The author refuses to copy real anime characters; archetype heroes are fixed, do not argue for copying.
Stress-test, do not praise. For each finding: severity (blocker/major/minor), exact section, what is wrong or missing, and a concrete fix with numbers. Check every number in the brief against docs/research/ and tools/econ_sim.py and list any that are unsupported or computed wrong (recompute where you can). Give your answers to the brief's §10 open questions in one line each.
Write your review to reviews/round-2/readiness.md (max 800 words, plain English). Do not edit any other file.
# Files
reviews/round-2/readiness.md
# Check
if (-not (Test-Path reviews/round-2/readiness.md)) { exit 1 }
