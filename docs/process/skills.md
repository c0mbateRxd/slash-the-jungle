# Claude Code skills for this project (chosen 2026-12-18)

The candidates came from a list the author supplied. Each repo was checked on GitHub (stars, last push, licence) and, if chosen, read in full before install. Star counts are as of 18 Dec 2026.

## Installed

| Skill | Source | Where | Why |
|---|---|---|---|
| systematic-debugging | obra/superpowers (340k stars, MIT) | `.claude/skills/` | M1–M4 are Luau builds tested in Studio. Root cause first and one change at a time stop guess-and-check loops. Adapted to our checks; the TypeScript and shell examples were left out. |
| verification-before-completion | obra/superpowers | `.claude/skills/` | No "done" without fresh `rojo build`, `selene src`, `selfTest()` or sim output. It answers the LESSONS rows about trusting worker reports. |
| Karpathy principles | multica-ai/andrej-karpathy-skills (242k stars, MIT) | one line in `CLAUDE.md` | Think first, simplicity, surgical changes, goal-driven checks, in 4 rules |
| Same rules for workers | — | `conductor/workflow.md` | Gemini and OpenCode workers do not load Claude skills, so the two rules are written there too |

## Already present (not reinstalled)

ponytail (minimal code), unslop (anti-AI-slop UI), humanizer (writing), Anthropic skills (docx, pdf, pptx, xlsx), the EGM review skills, claude-conductor, and Claude Code's built-in memory.

## Not installed, with reasons

| Skill | Stars | Reason |
|---|---|---|
| Superpowers' other skills (brainstorming, writing-plans, executing-plans, subagent-driven-development, TDD) | — | These overlap EGM and conductor, which already run this project. Its `using-superpowers` bootstrap would compete with conductor's routing. TDD frameworks don't fit Roblox, so our `selfTest()` pattern covers testing. |
| mattpocock/skills | 352k | Aimed at TypeScript engineering |
| ECC (affaan-m) | 325k | A full harness (memory, hooks, security) that overlaps conductor and built-in memory; too much surface for no clear gain |
| gstack (garrytan) | 145k | Its review, QA and PR roles overlap `/code-review` and conductor |
| BMAD-METHOD, GSD | 57k, 64k | Spec-to-plan methods; EGM and conductor already did this for us |
| ui-ux-pro-max, taste-skill, impeccable | 165k, 131k, 128k | Built for web HTML/CSS; our UI is Roblox ScreenGui, and unslop covers the anti-slop review |
| caveman | 127k | Shorter replies to save tokens; ponytail already keeps output short, and terse answers have hurt clarity here before |
| claude-mem | 123k | Duplicates built-in memory |
| graphify, Understand-Anything | 162k, 97k | Code maps; worth revisiting after M2 once `src/` exists |
| Agent-Reach, last30days | 122k, 86k | Social research (Reddit, X, YouTube). Useful for live ops after launch, but they install CLIs and optional logins; revisit at M5 |
| marketingskills (coreyhaines31) | 67k | Useful for the launch (copy, ad creative, community). Install the 3–4 relevant skills at M4–M5, after reading them |
| headroom, HyperFrames, OpenMontage, PPT Master, Career Ops, "I Have ADHD", Agent Skills handbook | — | Not relevant to building this game |
| Hallmark | — | No matching repo found on GitHub |
