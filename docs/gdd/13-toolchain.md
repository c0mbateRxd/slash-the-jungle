# 13 · Toolchain, Accounts and Services

Part of the [GDD master](00-master.md). Source: `docs/research/tools-2026-12.md` (researched 2026-12-18; prices in USD).
**Install policy (user decision, 2026-12-18): install only Rojo and Selene for building.** Everything marked *optional* stays uninstalled unless the user changes that decision.

## Software

| Tool | Status | What it is for | Install / cost |
|---|---|---|---|
| Roblox Studio | **required** (installed) | editor, playtest, publish | free; Windows 10+, 3 GB RAM |
| Rojo 7.8.1 | **required** | syncs `src/` into Studio | `cargo install rojo --version 7.8.0` or the release zip; `rojo plugin install`; free. 7.8 changed `rojo upload` endpoints (old API key scopes broke) |
| Claude Code | **required** (installed) | the orchestrating agent (it plans and reviews; the conductor's free worker models in the last table build) | Pro $20/month |
| Studio MCP server + Roblox Studio agent plugin | **required** | lets the agent read the game tree, run playtests, read the console, take screenshots (never edit synced scripts, per CLAUDE.md) | free; Studio → Assistant → Settings → MCP Servers; `/plugin` → "Roblox Studio" |
| Python 3 | **required** (installed) | `tools/econ_sim.py` | free |
| Git | **required** (installed) | version control | free |
| ProfileStore 1.0.3 | **required** (vendored file, not a tool) | player data | Apache-2.0, copied into `src/server/Data/` |
| Selene 0.33.0 | installed 2026-12-18 | lint: undefined globals, typos, shadowing; `selene.toml` sets `std = "roblox"` | free single binary (Windows build in `~/.local/bin`); added after the external Gemini review because free worker models write most of the Luau |
| luau-lsp / luau-analyze | optional | type checking outside Studio | free |
| Lune 0.11.2 | optional | run pure-module tests (`Formulas`, `SummonOdds`) outside Studio | free. Without it, self-tests run in Studio through MCP |
| TestEZ / Jest-Lua | not used | test frameworks | the project uses assert-based self-tests instead |

## Roblox account and money

| Need | Requirement | Cost |
|---|---|---|
| Publish for all ages | age check, good standing, content questionnaire, 2FA, and one of: refundable 1,000 R$ fee, or 2 months of Premium | 1,000 R$ refundable |
| Group (optional; owns the game) | 100 R$ once. Group-owned Open Cloud keys cannot publish | 100 R$ |
| DevEx (cash out) | 13+, 30,000 earned Robux, DevEx portal account | $0.0038 per R$ earned after 5 Sep 2025 |
| Ads Manager (soft-launch test, §10) | 13+, verified email | about $110 for ~10,000 plays |
| Rewarded video ads (free Keep Loot) | 13+, ID-verified, public game with ≥ 2,000 unique visitors a month; rewards cannot be Robux; only 13+ players see them | free |
| Audio uploads | 100 a month if ID-verified, 10 if not; max 7 min | free |

## Open Cloud keys (create.roblox.com/dashboard/credentials)

| Key scope | Used for |
|---|---|
| `universe-datastores` | writing `LiveOps/Schedule` to start and stop events without republishing ([08](08-liveops-events.md)) |
| `universe:publish` (optional) | publishing from a script; manual publish from Studio is the default |

## Analytics and limits

Creator Analytics is free (benchmarks appear above 100 DAU). `AnalyticsService` limits: 3 custom fields, 10 funnels, 100 custom event names, 8,000 field-value combinations per experience. Our plan uses 1 funnel (FTUE) and 16 event names, each with at most 3 low-variety fields ([10](10-launch-analytics.md)), well inside the limits.

## Assets

Creator Store (sounds, models) through the Toolbox; Material Generator for tiling textures; `generate_mesh` for bosses ([12](12-art-style.md)). Thumbnails 1920 × 1080 (up to 10, home set under 3 MB); icon 512 × 512.

## Worker models for research and reviews (conductor)

| Tier | Model | State on 2026-12-18 |
|---|---|---|
| agy-low/medium/high | Gemini 4 Hydrogen | working; folder-trust prompt on first start (the watchdog presses Enter) |
| zen-mimo, zen-deepseek, zen-hy | OpenCode free models | **free daily quota exhausted** mid-session |
| oc-ultra / oc-fast | OpenRouter `nvidia/nemotron-3-ultra-550b-a55b:free` / `nemotron-3.5-lightning:free` | fallback for web chores |
| (not in roster) | OpenRouter `z-ai/glm-5.3:free`, 1M context, tool use | second fallback (from the live list of 17 free models) |
