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
- Data: DataStore via ProfileStore (DataSchema.luau, SchemaVersion, Reconcile on join); leaderboards via OrderedDataStore, written at most once every 60 s per player.
- Workspace.StreamingEnabled = false; all visual pools live on the client; one lane per player, 12-player servers.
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

## Milestones (one conductor track each; lean V1 after round 1)
| # | Track | Done when (verified in a Studio playtest) |
|---|---|---|
| M1 | Feel slice: IAS move + PlaneConstraint + camera, jump, double-jump slam, auto-swing, client vine pool (60 parts), per-player lane, batched server-checked cuts (≤5/s), coins, Telemetry.luau, ZoneConfig + DataSchema | 0 console errors; cutting 300 vines creates 0 new instances after warm-up; frame ≤ 16.6 ms in a phone-sized viewport |
| M2 | Delve loop: Spore meter, depth multiplier, unbanked bag, regrowth (vines with 25% HP), channelled/paid Recall, auto-bank, death drop, upgrade cards, ProfileStore save | A rejoin keeps coins and upgrades; the economy self-test passes |
| M3 | Zone 2 + Heartroot boss (0.8 s warnings), thorn waves, aerial pods, Sprout hatching | Boss beatable from a fresh save in a test run |
| M4 | Grove (coins/s, mutation roll every 10 min, 8 h offline popup), Mega-Pod carry + 15-min server event, 3 passes + 2 products with receipt safety (50-ID cache, 10 s wait) | A test purchase survives a forced server shutdown; a 12-player event stays under 300 draw calls |
| M5 | FTUE script (first 60 s), playtime/login gifts, depth leaderboard, event schedule key, Saturday update checklist, publish | First upgrade in ≤ 30 s in 5 of 5 fresh runs; then soft launch and read D1 |
