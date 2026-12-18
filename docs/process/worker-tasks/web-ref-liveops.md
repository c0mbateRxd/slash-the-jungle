# Meta role=chore size=small
# Goal
Build-reference collection for a Roblox game (design docs in docs/gdd/, build plan in docs/designs/slash-the-jungle-v1.md; read 09-tech-architecture.md first for context, then the GDD files named below). Builders will use your file as their reference shelf while coding, so quality matters more than volume.

Topic: Live ops: reading a schedule from DataStore with polling and jitter, MessagingService limits and use for live updates, Open Cloud DataStore API to edit a key without publishing, MemoryStoreService limits, redeem-code systems (patterns and pitfalls), badges (BadgeService) limits, experience events/updates announcements, Roblox update-cadence best practice; Studio settings that Rojo cannot set (Players.MaxPlayers, avatar settings) and how to set them
GDD files to read for what is needed: 08-liveops-events.md, 09-tech-architecture.md

Search the web now (official create.roblox.com/docs pages and engine API reference first, then DevForum posts by Roblox staff or well-known developers, then open-source GitHub repos with licence and star count, then quality tutorials). Open each page and check it is current (2025–2026 preferred; note the date). For every item the build needs:
- the exact API names, property types, enums, limits and numbers, quoted from the page;
- the URL, source type (official / staff post / repo + licence + stars / community), date checked 2026-12-18, trust high/medium/low;
- which module or GDD section of ours it serves.
Mark anything you could not confirm as UNVERIFIED. Never invent a URL. Do not copy large code blocks; short API snippets (≤ 5 lines) are fine. Add a final "Gaps" list: what you could not find.

Write report.md (1,000–1,800 words): one section per sub-topic, each a table: Need | Source (URL) | Type | Trust | Key facts.
# Files
report.md
# Check
if (-not (Test-Path report.md)) { exit 1 }
