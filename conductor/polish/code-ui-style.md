# Meta role=coder size=standard
# Goal
Polish the whole UI so it looks designed, not default (apply the unslop principles: one clear visual direction from the game itself, consistent spacing scale, no default grey boxes, no emoji labels, no gradients-for-the-sake-of-it). Create src/client/Style.luau: one place for UI building helpers (panel with UICorner + UIStroke + UIPadding, primary/secondary/disabled button styles with press feedback via a quick size tween, title/body text styles using a chunky rounded font like FredokaOne or BuilderSans Bold, Amber coin colour accent, jungle palette from GDD 06/12). Restyle src/client/Hud.luau (top bar, Spore bar with a colour shift as Spore falls, Recall, Upgrades panel and cards) and every panel in src/client/Features/ (HubMenu, SummonPanel, SquadPanel, IndexPanel, ShopPanel, OfferCards, MorePanel, JoinCard) to use Style. Keep layout rules: HUD in the top 40%, touch >= 44 px, text >= 16 px, fits 705x338. Behaviour and remote calls unchanged. Visual only: never change damage, HP, coins, server logic or Economy.json values. Art direction: docs/gdd/12-art-style.md and docs/gdd/16-map-world.md (saturated toy-like low-poly Parts + Neon, zone palettes in src/shared/Config/Zones.luau, no meshes or Blender), mobile budgets docs/gdd/15-optimization.md (lane Parts <= 500, <= 40 active emitters, CastShadow false on small parts, no Instance.new in per-frame code). Side camera at +z looking at z = 0: never put anything between lane and camera (z > 2). Read CLAUDE.md, docs/LESSONS.md and .conductor/project.md rules first. Touch only your # Files.
# Files
src/client/Style.luau
src/client/Hud.luau
src/client/Features/HubMenu.luau
src/client/Features/SummonPanel.luau
src/client/Features/SquadPanel.luau
src/client/Features/IndexPanel.luau
src/client/Features/ShopPanel.luau
src/client/Features/OfferCards.luau
src/client/Features/MorePanel.luau
src/client/Features/JoinCard.luau
# Check
rojo build -o build.rbxlx; if ($LASTEXITCODE -ne 0) { exit 1 }; selene src; if ($LASTEXITCODE -ne 0) { exit 1 }; python tools/econ_sim.py --test; if ($LASTEXITCODE -ne 0) { exit 1 }