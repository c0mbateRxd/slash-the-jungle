# Meta role=chore size=small
# Goal
Web research on official Roblox Creator Docs (create.roblox.com/docs) and DevForum, current as of late 2026. Write report.md (max 900 words) with source URLs and short Luau snippets/APIs named exactly. Mark anything unverified.
1. Side-scrolling 2.5D: best current way to lock camera (Camera.CameraType Scriptable + RenderStep binding priority, or BindToRenderStep after Camera) and restrict character movement to one axis with jump, working with the default mobile thumbstick (ControlModule/PlayerModule, ContextActionService, Humanoid:Move, AlignPosition/PlaneConstraint). Is there a PlaneConstraint or official 2D sample? Any 2025-2026 engine changes (new input system "Input Action System"/InputContext, PlayerModule changes)?
2. Object pooling for hundreds of parts + BillboardGui damage text: recommended patterns (reparent vs CFrame far away, BulkMoveTo, PartCache module status, Parallel Luau, StreamingEnabled impact), Part count limits on mobile.
3. ProfileStore (by loleris): current version, install method (pesde/wally/raw module), session locking API (StartSessionAsync, EndSession, OnSessionEnd), and the official recommended pattern for MarketplaceService.ProcessReceipt with ProfileStore (purchase ID cache, returning NotProcessedYet). Any 2025-2026 Roblox changes to ProcessReceipt or DataStore limits/pricing (DataStore storage limits per experience).
4. Roblox Studio built-in MCP server: does it exist, what tools it exposes, how to connect Claude Code.
5. Rokit: install command on Windows, and how to add rojo, stylua, selene via rokit.toml. Current versions.
# Files
report.md
# Check
if (-not (Test-Path report.md)) { exit 1 }
