Full details: docs/gdd/09-tech-architecture.md and docs/gdd/13-toolchain.md.
- Roblox Studio + Studio MCP (roblox-studio-agent-plugin): playtests, console, screenshots. Never edit synced scripts through MCP.
- Rojo 7.8.0: syncs src/. The only installed build tool (user decision 2026-12-18: no Rokit, StyLua, Selene, luau-lsp, Lune). Worker check = `rojo build` + in-Studio self-tests via MCP.
- Git, one commit per verified task. Python 3 for tools/econ_sim.py.
- ProfileStore 1.0.3 vendored at src/server/Data/ProfileStore.luau.
- Vanilla Luau modules. No Knit, Flamework, React-Lua, Fusion.
- Input Action System; PlaneConstraint; Scriptable camera at RenderPriority.Camera + 1.
- Pools for vines, damage text and sounds; StreamingEnabled = false; 12-player servers.
