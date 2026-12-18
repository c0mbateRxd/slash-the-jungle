# Meta role=chore size=small
# Goal
Web research, today is 2026-12-18. Write report.md (max 900 words), source URL for every claim, mark UNVERIFIED items.
1. Art styles of top Roblox games 2025-2026 and their thumbnails/icons (Grow a Garden, Steal a Brainrot, Anime Pixel Legends, Anime Vanguards, 99 Nights, Blade Ball): what makes icons/thumbnails click (faces, big text, bright saturated colors, characters reacting), any DevForum/creator data on icon or thumbnail A/B test results.
2. Making stylized anime-like characters WITHOUT Blender in Roblox: (a) NPC rigs wearing Roblox catalog accessories (hair, faces): can a game insert free or Roblox-made catalog accessories onto NPCs (InsertService/AssetService rules, HumanoidDescription:ApplyDescription on NPCs, ownership rules)? (b) Part-built chibi rigs; (c) 2D sprites via ImageLabel/BillboardGui or EditableImage, sprite sheet animation in Roblox; (d) Studio AI tools in 2026 (generate_mesh, Cube 3D, avatar generation, material generator): quality and limits.
3. Performance cost on mobile of each approach (parts/triangles/draw calls per character, BillboardGui cost).
# Files
report.md
# Check
if (-not (Test-Path report.md)) { exit 1 }
