# Meta role=researcher size=small
# Goal
All project files are in C:/Users/tekke/OneDrive/Desktop/robloxGame/ (read them there, read only; every path below except your output file is relative to that folder). You are an EGM Goldfish reviewer, Mode: BRAINSTORM, round 10. First read your persona: docs/egm/personas/implementation_readiness.md (and docs/egm/resources files it names). Apply that lens only.
Target: the whole GDD, starting at docs/gdd/00-master.md, then every file 01 to 13 in docs/gdd/, then design_draft.md (the file-by-file build plan; check it against the GDD). Numbers: tools/economy.json and tools/econ_sim.py (read only). Evidence: docs/research/*.md and docs/research/sim-v7-results.txt. Past mistakes: docs/LESSONS.md. Round-3 to 9 rejected proposals are listed at the end of docs/gdd/11-risks-alternatives.md: only re-raise one with new evidence.
Author goal: widest Roblox audience, retention, most Robux for a solo developer, built only on what is proven in other games; no made-up data. The GDD must be complete enough to build V1 in one pass with no design decisions left. Fixed decisions you must not argue against: the 8 locked decisions in 00-master.md.
Stress-test, do not praise. For each finding: severity (blocker/major/minor), file and section, what is wrong or missing, concrete fix with numbers. Check numbers against economy.json, the simulator output and docs/research; list contradictions between files; list anything a builder would still have to decide. Max 800 words.
Write your review to reviews/round-10/readiness.md. Do not edit any other file.
# Files
reviews/round-10/readiness.md
# Check
if (-not (Test-Path reviews/round-10/readiness.md)) { exit 1 }
