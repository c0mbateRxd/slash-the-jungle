# Conductor files to generate after the concept is picked

Nothing below exists yet. These are the files as drafted for Concept A (Rootbound). Names change if another concept is picked.

## product.md
```markdown
# Rootbound
2.5D side-scrolling delve-and-retreat incremental for Roblox, phone first.
Loop: cut into regrowing vines → depth multiplier grows → Spore meter drains → cut back out → bank → hatch Sprouts → upgrade → break the Heartroot boss.
Players: Roblox 9–16, ~80% mobile sessions.
Success: D1 ≥ 12% (peer median), session ≥ 19 min, payer rate ≥ 5% of daily players.
Non-goals V1: PvP theft, trading before M5, custom meshes, external backends.
```

## tech-stack.md
```markdown
- Roblox Studio + built-in MCP server (roblox-studio-agent-plugin) for playtests, console output, screenshots.
- Rojo 7.8.0 (+ Studio plugin) syncs src/ to Studio. The only installed tool.
- Git, one commit per verified task.
- ProfileStore 1.0.3: one ModuleScript copied to src/server/Vendor/ProfileStore.luau.
- Vanilla Luau modules only. No Knit, Flamework, React-Lua, Fusion, Rokit, StyLua, Selene (author decision 2026-12-18).
- Input: Input Action System (InputAction/InputContext). Never PlayerModule:GetMoveVector (removed mid-2027).
- Movement: PlaneConstraint on the character; camera Scriptable via BindToRenderStep(Camera+1).
- Pools: CFrame-park far away, BulkMoveTo for groups, 24 pooled BillboardGuis for damage text.
- Data: DataStore via ProfileStore; leaderboards via OrderedDataStore.
```

## workflow.md
```markdown
1. Opus plans a milestone into tasks (≤3 owned files each) in .conductor/tasks/.
2. Free workers (agy-medium / Zen) build in worktrees; check = `rojo build default.project.json -o build.rbxl`.
3. Pure-math modules (Economy, Oxygen, Costs) ship with a `*.spec.luau` self-test; Opus runs them in Studio via MCP execute_luau after merge.
4. After each milestone: Studio MCP playtest (start_stop_play), read get_console_output, require zero errors, screenshot, commit.
5. Content (zones, Sprouts, mutations, bosses, products) = rows in src/shared/Config only. A Saturday update must need zero logic edits.
```

## CLAUDE.md
```markdown
- Edit .luau only in src/ (Rojo). Never edit synced scripts through Studio MCP.
- Server owns all currency (integers). Client plays effects instantly and sends RequestCut; the server checks reach, cooldown and position.
- No magic numbers outside src/shared/Config.
- No Instance.new/Destroy in hot loops for foliage, loot or damage text: use src/shared/Pool.luau.
- Receipts: grant, record PurchaseId, wait for it in Profile.LastSavedData before PurchaseGranted.
- HUD in the top 40% of the screen; max 2 custom combat buttons + Jump; touch targets ≥ 44 px; font ≥ 16 px.
```

## default.project.json
```json
{
  "name": "Rootbound",
  "tree": {
    "$className": "DataModel",
    "ReplicatedStorage": {
      "Shared": { "$path": "src/shared" }
    },
    "ServerScriptService": {
      "Server": { "$path": "src/server" }
    },
    "StarterPlayer": {
      "StarterPlayerScripts": {
        "Client": { "$path": "src/client" }
      }
    }
  }
}
```

## Milestones (one conductor track each)
| # | Track | Done when (verified in a Studio playtest) |
|---|---|---|
| M1 | Feel slice: camera, 1D move + jump + slam, auto-swing, pooled vine wall, server-checked cuts, coins | 60 FPS on a phone-sized viewport, 0 console errors, cutting 300 vines spawns 0 new instances after warm-up |
| M2 | Delve loop: Spore meter, depth multiplier, unbanked bag, regrowth behind the player, death drop, Recall, upgrade cards, ProfileStore save | A rejoin keeps coins and upgrades; the economy self-test passes |
| M3 | Zone 1 boss + Zone 2, thorn waves, aerial pods, Sprout hatching with roll animation | Boss beatable in ~15 min of play from a fresh save |
| M4 | Grove AFK hub, weather mutations, offline popup (8 h cap), Bloom Surge event every 15 min, passes and products with receipt safety | A test purchase survives a forced server shutdown |
| M5 | FTUE pass (first 60 s script), playtime/login gifts, leaderboards, analytics funnel events, Zones 3–5 as config, Saturday update checklist | A new player reaches the first upgrade in ≤ 30 s in 5 of 5 test runs |
