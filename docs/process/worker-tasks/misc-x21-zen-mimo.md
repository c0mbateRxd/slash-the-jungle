# Meta role=researcher size=small
# Goal
You are an EGM Goldfish reviewer, Mode: BRAINSTORM, round 21. First read your persona: docs/egm/personas/implementation_readiness.md (and docs/egm/resources files it names). Apply that lens only.
Target: the whole GDD, starting at docs/gdd/00-master.md, then every file 01 to 13 in docs/gdd/, then design_draft.md (the file-by-file build plan; check it against the GDD). Numbers: tools/economy.json and tools/econ_sim.py (read only). Evidence: docs/research/*.md and docs/research/sim-v10-results.txt. Past mistakes: docs/LESSONS.md. Round-3 to 20 rejected (and the Opus and author-decision tables at the end of 11) proposals are listed at the end of docs/gdd/11-risks-alternatives.md: only re-raise one with new evidence.
Author goal: widest Roblox audience, retention, most Robux for a solo developer, built only on what is proven in other games; no made-up data. The GDD must be complete enough to build V1 in one pass with no design decisions left. Fixed decisions you must not argue against: the 8 locked decisions in 00-master.md.
Stress-test, do not praise. For each finding: severity (blocker/major/minor), file and section, what is wrong or missing, concrete fix with numbers. Check numbers against economy.json, the simulator output and docs/research; list contradictions between files; list anything a builder would still have to decide. Max 800 words.
Write your review to reviews/round-21/readiness.md. Do not edit any other file.
# Files
reviews/round-21/readiness.md
# Check
if (-not (Test-Path reviews/round-21/readiness.md)) { exit 1 }

Also check, as a Blocker if broken: the 8 GrassChopper-edge guardrails in docs/gdd/00-master.md ("The edge"). Flag any rule, number, product or feature that removes risk from a delve, makes depth not matter, sells a skip, makes cutting less central, or turns the game toward a generic Roblox grass simulator (open mowing field, coin-bought area gates, pet eggs as main progression, AFK zones, clickers).

This is the FINAL round. Also read docs/designs/slash-the-jungle-v1.md and conductor/*.md; report only issues that would make a builder guess or would break money, retention, Roblox rules, or the edge. If nothing is left, say "Nothing left to change" explicitly.
