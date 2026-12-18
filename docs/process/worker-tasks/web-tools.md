# Meta role=chore size=small
# Goal
Web research, today is 2026-12-18. Write report.md (max 1000 words), source URL for every item, mark UNVERIFIED items.
List what a solo developer needs to build, test, publish and run a Roblox game in late 2026 from a Windows PC using Claude Code and Rojo, with install method and cost: Roblox Studio, Rojo 7.8 + Studio plugin, Roblox Studio built-in MCP server + roblox-studio-agent-plugin for Claude Code, Selene, Luau LSP / luau-analyze CLI (can it type-check without Studio?), Lune (run Luau scripts/tests outside Studio), TestEZ or Jest-Lua for unit tests, ProfileStore, Open Cloud API keys (what for: publishing places, DataStore access, analytics), Rojo CI/GitHub Actions publish flow, asset tools (Creator Store free sounds/meshes/decals, Studio Material generator, generate_mesh, upload_image limits), thumbnail/icon creation tools, Roblox account requirements (ID verification, 13+, DevEx eligibility: 30,000 Robux minimum, age 13+, verified email), group creation cost, ads manager requirements, rewarded video ads eligibility, analytics (Creator Analytics, AnalyticsService custom events and funnels limits).
For each: what it is, why needed, install command or URL, cost, and any 2026 version number.
# Files
report.md
# Check
if (-not (Test-Path report.md)) { exit 1 }
