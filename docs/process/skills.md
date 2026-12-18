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

## Roblox and game-dev tools, planned by milestone (research 2026-12-18)

Source: [docs/research/skills/roblox-skills-mcp.md](../research/skills/roblox-skills-mcp.md). Stars, licences and archived flags were checked with `gh api` on 18 Dec 2026. Read every skill file before installing it, and apply none that assumes Rokit, StyLua, luau-lsp, Lune, Knit, Fusion or React-Lua (13-toolchain).

| When | Tool | Stars, licence | Use |
|---|---|---|---|
| M1 | Built-in Roblox Studio MCP | official | Run `selfTest()` and inspect Rojo-built instances; never edit synced scripts through it (CLAUDE.md) |
| M1 | nonlooped/roblox-suite, subset: core, rojo, networking, datastores, user-interfaces, testing, audit | 51, MIT | Skills based on the Roblox docs for vanilla Luau and Rojo. Young repo (created Jun 2026), so read every file before installing |
| M2 | TabooHarmony/roblox-brain: core, gameplay | 284, MIT | Short notes on engine traps, mobile defaults and recent API changes |
| M2 | gamedev-skills/awesome-gamedev-agent-skills: game-feel, audio-design only | 16.3k, Apache-2.0 | Hit-stop, particles and sound feel for combat polish |
| M2–M3 | Chrrxs/robloxstudio-mcp | 440, MIT | Scripted playtests, 12-player tests, MicroProfiler capture and screenshots for the GDD 15 budgets. Runs an npx server and a Studio plugin |
| M4 | frrazer/roblox-analytics-mcp | 2, MIT | Read D1 and the FTUE funnel from Open Cloud. Read its source first; use a read-only key kept outside the repo |
| Skip | Roblox/studio-rust-mcp-server, boshyxd/robloxstudio-mcp | — | Archived |
| Skip | weppy-roblox-mcp, rbsmithy | — | Paid tiers, a remote installer script, and two-way sync that fights Rojo |
| Skip | Claude-Code-Game-Studios (43.6k), claude-code-game-development | — | Large agent trees for browser, Unity and Godot that compete with conductor |
