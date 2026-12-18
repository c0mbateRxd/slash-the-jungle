# Meta role=researcher size=small
# Goal
You are an EGM Goldfish reviewer, Mode: BRAINSTORM. First read your persona: docs/egm/personas/implementation_readiness.md (and any docs/egm/resources files it names). Apply that lens only.
Target: concepts_brief.md (three Roblox game concepts A/B/C, ranking, recommendation) and conductor_preview.md. Evidence: docs/research/market-2026-12.md and docs/research/luau-tech-2026-12.md. Background: GAME_BRIEF.md.
The author's goal: maximum mass Roblox audience, retention, and Robux revenue for a solo developer; concepts may be mixed.
Stress-test, do not praise. For each finding give: severity (blocker/major/minor), the exact section, what is wrong or missing, and a concrete fix with numbers where possible. Say which concept (or mix) you would pick under your lens and why, in 3 lines. Flag any number in the brief that the research files do not support.
Write your review to reviews/round-1/readiness.md (max 700 words, plain English). Do not edit any other file.
# Files
reviews/round-1/readiness.md
# Check
if (-not (Test-Path reviews/round-1/readiness.md)) { exit 1 }
