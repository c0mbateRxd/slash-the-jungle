Full details: docs/gdd/09-tech-architecture.md and docs/gdd/13-toolchain.md. Performance rules and budgets: docs/gdd/15-optimization.md. Names: docs/gdd/14-naming.md.
- Roblox Studio + Studio MCP (roblox-studio-agent-plugin): playtests, console, screenshots. Never edit synced scripts through MCP.
- Rojo 7.8.1: syncs src/. Installed tools: Rojo and Selene 0.33.0 (`selene.toml`: `std = "roblox"`; user decision 2026-12-18; still no Rokit, StyLua, luau-lsp, Lune). Worker check = `rojo build` + `selene src` with 0 errors + in-Studio self-tests via MCP.
- Git, one commit per verified task. Python 3 for tools/econ_sim.py.
- ProfileStore 1.0.3, to be vendored in M1 from a pinned commit (09) at src/server/Data/ProfileStore.luau.
- Vanilla Luau modules. No Knit, Flamework, React-Lua, Fusion.
- Input Action System; PlaneConstraint; Scriptable camera at RenderPriority.Camera + 1.
- Pools for vines, damage text and sounds; StreamingEnabled = false; 12-player servers.
- No legacy `wait()`/`spawn()`/`delay()` (Selene does not catch them): the worker check also greps for them (GDD 15 rule 22).
