1. Opus plans a milestone into tasks (≤3 owned files each) in .conductor/tasks/.
2. Free workers (agy-medium / Zen) build in worktrees; check = `rojo build default.project.json -o build.rbxl`.
3. Pure-math modules (Economy, Oxygen, Costs) ship with a `*.spec.luau` self-test; Opus runs them in Studio via MCP execute_luau after merge.
4. After each milestone: Studio MCP playtest (start_stop_play), read get_console_output, require zero errors, screenshot, commit.
5. Content (zones, Sprouts, mutations, bosses, products) = rows in src/shared/Config only. A Saturday update must need zero logic edits.
