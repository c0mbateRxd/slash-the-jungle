# Meta role=chore size=small
# Goal
Web research, today is 2026-12-18. Write report.md (max 1000 words), source URL for every claim, mark UNVERIFIED items.
1. HUD/UI layouts of top Roblox games on mobile (Grow a Garden, Steal a Brainrot, Pet Simulator 99, Anime Vanguards, Anime Pixel Legends, Sol's RNG, Bee Swarm): number of always-visible buttons, where they sit (left rail, top bar, bottom bar), currency display, notification dots, how shops open, how many taps to buy, auto/2x speed toggles. Use wiki screenshots descriptions, YouTube guides, DevForum UI threads.
2. Roblox mobile UI guidance: official Creator Docs on mobile UI, safe areas (GuiService:GetGuiInset, ScreenInsets), recommended touch target sizes, ContextActionService/touch buttons, UI scaling (UIScale, AspectRatio), TextScaled pitfalls, and 2025-2026 UI changes (new "UI Styling" / StyleSheets, Roblox top bar changes).
3. Player and DevForum complaints about cluttered Roblox UIs and popup spam; any data on UI simplicity vs retention.
# Files
report.md
# Check
if (-not (Test-Path report.md)) { exit 1 }
