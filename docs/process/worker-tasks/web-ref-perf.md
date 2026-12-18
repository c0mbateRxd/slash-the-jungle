# Meta role=chore size=small
# Goal
Build-reference collection for a Roblox game (design docs in docs/gdd/, build plan in docs/designs/slash-the-jungle-v1.md; read 09-tech-architecture.md first for context, then the GDD files named below). Builders will use your file as their reference shelf while coding, so quality matters more than volume.

Topic: Performance on phones: object pooling (PartCache repo, BulkMoveTo, CFrame parking vs reparenting), part and draw-call budgets on mobile, MicroProfiler use, StreamingEnabled trade-offs, ParticleEmitter:Emit and pooling, BillboardGui damage numbers cost, TweenService cost, Parallel Luau when useful; SoundService: SoundGroups, CompressorSoundEffect sidechain ducking, PlaybackSpeed pitch combos, audio asset library and licensing
GDD files to read for what is needed: 09-tech-architecture.md, 07-audio.md, 12-art-style.md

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
