# Prompt audit: p02 (launch readiness, retention, platform, live-ops)

**Verdict:** 96 requirements: 46 DONE, 32 PARTIAL, 3 MISSING, 15 STUDIO-ONLY. The modules exist and build, but playtime claims never show as claimed, controller panel navigation never engages, and the soft-shutdown overlay is never drawn.

Source: `docs/review/prompts/p02.md`. Paths are relative to `src/` unless they start with `docs/`, `tools/`, `default.project.json` or `CLAUDE.md`. Line numbers are as of commit `4b3118d`. Findings come from reading code; nothing was run in Studio.

Checks run for this audit: `rojo build` passed, `selene src` reported 0 errors and 0 warnings, the legacy `wait`/`spawn`/`delay` grep had 0 matches, `econ_sim.py --test` passed and `--parity` (run on a copy) matched the committed `Parity.json`.

## Requirements

| # | Requirement (short) | Status | Evidence | Gap / what to do |
|---|---|---|---|---|
| **Execution and boundaries** | | | | |
| 1 | Read CLAUDE.md, GDD, live src and the open Studio place first | STUDIO-ONLY | prompt line 4 | Not provable from the repo. |
| 2 | Waves 1 to 4, commit after each wave | PARTIAL | git `1d09707`, `e1fc460`, `cd596e9`, `ad013d5`, `397b9a8` | Committed per worker branch, not per wave. No Wave 4 verify commit for this pass. |
| 3 | Model routing (sonnet build, haiku audit and lint, no Opus subagents, single Studio writer) | PARTIAL | commit subjects of `1d09707`, `e1fc460`, `cd596e9` say "Sonnet worker" | No trace of haiku work. Process only. |
| 4 | `.luau` edited only in `src/` | DONE | `default.project.json:192`, `:196` | |
| 5 | Studio MCP only for props, playtests, capture, output | STUDIO-ONLY | | Check the place for scripts that are not Rojo-synced. |
| 6 | Keep core gameplay and economy balance | DONE | `tools/econ_sim.py:329`; `--test` and `--parity` passed | |
| 7 | Keep RemoteGuard anti-cheat on new remotes | DONE | `server/Features/Playtime.luau:128`, `:141`; `server/AdminQA.luau:208` | |
| 8 | Keep May 2026 compliance | STUDIO-ONLY | `client/Features/SummonPanel.luau:173` | Disclaimer and restricted flag are still there. Confirm the restricted flow live. |
| 9 | Mobile budget: frame time at most 16.67 ms | STUDIO-ONLY | | MicroProfiler on a phone profile. |
| 10 | Mobile budget: at most 300 draw calls | STUDIO-ONLY | | Render stats in hub and lane. |
| 11 | Mobile budget: 0 hot-loop allocations | STUDIO-ONLY | `client/Features/GuideBeams.luau:133` | New loops reuse instances. `PlaytimeView` builds small tables once a second; profile it. |
| **1. Onboarding** | | | | |
| 12 | Hide Base Plots until 2 or more heroes | PARTIAL | `shared/Config/Economy.json:615`; `client/Features/HubMenu.luau:45`, `:73` | Also unlocks on zone 1 clear, even with fewer than 2 heroes. |
| 13 | Hide Pets until first bank or unlock | DONE | `shared/Config/Economy.json:615`; `client/Features/HubMenu.luau:45` | |
| 14 | Hide Rebirth until zone 1 is cleared | PARTIAL | `client/Hud.luau:215` | Needs both zones cleared (matches GDD 04, not the prompt). Decide which wins. |
| 15 | Hide Daily Shop, Index, Codes until FTUE done | DONE | `shared/Config/Economy.json:612`, `:615` | Codes sit inside "More". |
| 16 | First 60 seconds uncluttered | PARTIAL | `client/Features/HubMenu.luau:481`; `client/Features/PlaytimeView.luau:116`; `client/Hud.luau:279` | The playtime pill and Upgrades button show on a fresh account. Hide the pill until first bank. |
| 17 | Pooled ground Beam arrow | PARTIAL | `client/Features/GuideBeams.luau:115`, `:133`; `shared/Config/Economy.json:637` | `texture = ""`, so it is a plain line with no arrow or direction. Add an arrow texture. |
| 18 | Beam step: join to lane entry (x = 0) | DONE | `client/Features/GuideBeams.luau:41`, `:72` | |
| 19 | Beam step: after first bank to Upgrade/Summon shrine | PARTIAL | `client/Features/GuideBeams.luau:41`, `:72` | No object with any configured shrine name exists in code or project file, so it likely points at the fallback spot. Check the Studio place; summoning is a HUD button. |
| 20 | Beam step: after 2nd hero to hub base plot | DONE | `client/Features/GuideBeams.luau:41`, `:72` | |
| 21 | Beam turns off as each step completes | DONE | `client/Features/GuideBeams.luau:41` | Also off for good after zone 1. |
| 22 | Minimal ReplicatedFirst loading screen | DONE | `client/ReplicatedFirst/Loader.client.luau:21`; `default.project.json:192` | |
| 23 | Preload only starter hero, HUD sprite sheet, hub and zone 1 textures | PARTIAL | `client/ReplicatedFirst/Loader.client.luau:65-69` | Preloads only the darkness mask, whose id is 0, so it preloads nothing. No hero or zone textures. |
| 24 | Hard 5 s loader timeout | DONE | `client/ReplicatedFirst/Loader.client.luau:62`; `shared/Config/Economy.json:624` | |
| 25 | Slashing within 5 s of joining | STUDIO-ONLY | | Time a published join on a phone. |
| **2. Retention and social** | | | | |
| 26 | Milestones at 5/10/20/30/45/60 min | DONE | `shared/Config/Economy.json:655` | |
| 27 | Server-tracked session timer, pauses after 120 s idle | DONE | `server/Features/Playtime.luau:35`; `shared/Config/Economy.json:652` | |
| 28 | Rewards: Amber, Gems, Trait Scrolls | DONE | `server/Features/Playtime.luau:50`; `shared/Config/Economy.json:655` | |
| 29 | A Rootheart Elixir at 45 min | PARTIAL | `server/Features/Playtime.luau:50` | Grants one generic Elixir. "Rootheart Elixir" does not exist as a name or item, and the panel does not list the reward. |
| 30 | Claimable HUD pill, red dot only when ready | PARTIAL | `client/Features/PlaytimeView.luau:61`, `:117`; `server/Features/Playtime.luau:77` | **Bug.** Server sends claimed keys as strings (`"1"`); the client looks up numbers. Claimed rows stay "Claim" and the dot never clears. The selfTest uses arrays, so it misses this. Use `claimed[tostring(index)]`. |
| 31 | Playtime panel with claim buttons | PARTIAL | `client/Features/PlaytimeView.luau:161-173` | Rows show minutes only, not what you get. Claimed state is broken (#30). |
| 32 | Pill fits the phone HUD | PARTIAL | `client/Features/PlaytimeView.luau:30`; `client/Features/HubMenu.luau:335`; `client/Ftue.luau:19` | Same row as the menu (now 7 buttons at 104 px) and the FTUE prompt. By the numbers it overlaps at 705 px width. Check on a device. |
| 33 | "Invite Friends" button in hub/HUD | PARTIAL | `client/Features/Invite.luau:27`; `client/Features/HubMenu.luau:481` | Labelled "Invite", and hidden until first bank. |
| 34 | CanSendGameInviteAsync and PromptGameInvite | DONE | `client/Features/Invite.luau:12`, `:31` | |
| 35 | Live friend-in-server boost readout | PARTIAL | `client/Features/Invite.luau:18`; `server/Lane.luau:1257` | Server never sends `FriendBoost`, so it never shows. Push it from the friend count. |
| 36 | Physical hub group chest | MISSING | `client/Features/PlaytimeView.luau:121` is a HUD button only | No chest prop or prompt in code. Check the Studio place, then wire a ProximityPrompt. |
| 37 | Server check with IsInGroupAsync | DONE | `server/Features/Playtime.luau:150` | |
| 38 | `groupId` in Events.luau, no-op while 0 | DONE | `shared/Config/Events.luau:14`; `server/Features/Playtime.luau:143` | |
| 39 | One-time `GroupChestClaimed`, default false | DONE | `server/Data/DataSchema.luau:117`; `server/Features/Playtime.luau:156` | |
| 40 | Chest wrapped in RemoteGuard plus anti-dupe lock | DONE | `server/Features/Playtime.luau:141`, `:149` | |
| **3. Soft shutdown** | | | | |
| 41 | SoftShutdown module wired into Bootstrap | DONE | `server/Bootstrap.server.luau:84`, `:91` | |
| 42 | Never runs in Studio | DONE | `server/SoftShutdown.luau:36`, `:56` | |
| 43 | Never races ProfileStore's profile release | PARTIAL | `server/Data/ProfileStore.luau:2209`; `server/Bootstrap.server.luau:83`; `server/Data/PlayerData.luau:186` | ProfileStore releases every profile in its own BindToClose while players are still teleporting. No kick, but anything earned in those seconds is lost. Test live. |
| 44 | "Updating to newest version..." overlay | MISSING | server fires at `server/SoftShutdown.luau:44` | No client listens to the `SoftShutdown` remote. Add the overlay. |
| 45 | Reserve a migration server | DONE | `server/SoftShutdown.luau:39` | |
| 46 | TeleportAsync with pcall retry | DONE | `server/SoftShutdown.luau:23` | Does not handle `TeleportInitFailed`. |
| 47 | Migration server sends players back after a delay | DONE | `server/SoftShutdown.luau:55-75` | |
| 48 | Works on a live update | STUDIO-ONLY | | Published place, 2+ players, shut down servers from Creator Hub. |
| **4. Gamepad and accessibility** | | | | |
| 49 | `Selectable = true` on interactive controls | DONE | `client/Features/GamepadNav.luau:69` | |
| 50 | `SelectionGroup = true` on modal panels | PARTIAL | `client/Features/GamepadNav.luau:23-27`, `:56` | **Bug.** A panel counts only if it has a `Modal` attribute or a child named `Close`. Nothing has either (`HubMenu.luau:382` leaves the default name), so this never runs. Name the close buttons `Close`. |
| 51 | Focus moves into a panel when it opens | PARTIAL | `client/Features/GamepadNav.luau:50` | Dead for the same reason as #50. |
| 52 | ButtonB closes the active modal | PARTIAL | `client/Features/GamepadNav.luau:104`; `client/Input.luau:125` | Stack is always empty (#50). ButtonB is also bound to Recall; recheck after the fix. |
| 53 | Clear SelectedObject on close so movement never locks | PARTIAL | `client/Features/GamepadNav.luau:50`; `client/Features/HubMenu.luau:445` | Cleared on menu open only; the close path never runs (#50). |
| 54 | Audit every button and panel with a controller | STUDIO-ONLY | | Also check reveal catcher, offer cards, join card, admin panel. |
| 55 | Respect PreferredTextSize | PARTIAL | `client/Features/GamepadNav.luau:88`, `:94` | Value is stored in `GamepadNav.scale` and nothing reads it. |
| 56 | Respect PreferredTransparency | PARTIAL | `client/Features/GamepadNav.luau:89`, `:95` | Same: stored, never applied. |
| **5. Localization, badges, chat** | | | | |
| 57 | `AutoLocalize = false` on dynamic counters, damage, timers | DONE | `client/Fx.luau:190`; `client/Hud.luau:418-495`; `docs/process/localization.md` | Spot-checked, not every label. |
| 58 | `AutoLocalize = false` on player usernames | PARTIAL | `server/Features/Leaderboards.luau:93-97` | Leaderboard labels show names and are not flagged; the audit only covered `src/client`. |
| 59 | Static UI text stays translatable and goes through Strings.luau | PARTIAL | `client/Hud.luau:505`; `docs/process/localization.md:47` | Many literals are inline ("Upgrades", "Collect", "Claim"). Some mixed labels lose translation entirely. |
| 60 | `{placeholder}` formatting, no broken concatenations | PARTIAL | `client/Hud.luau:339`; `docs/process/localization.md` | Uses `%s`/`%d` templates, not `{placeholder}`. |
| 61 | `server/Badges.luau` and `Config/Badges.luau` | DONE | `server/Badges.luau:22`; `shared/Config/Badges.luau:3` | |
| 62 | AwardBadge in pcall, cached per session, id 0 skipped | DONE | `server/Badges.luau:24-36` | A failed award is not retried that session. |
| 63 | Ten milestones wired | PARTIAL | `server/Badges.luau:49-65` | `full_plots` also fires when plots are only unlocked (`:62`); `session_60m` poll counts idle time (`:64`). `docs/process/launch-checklist.md` says Lane and Pets call `award`; they do not (poll only). |
| 64 | Badge ids filled | PARTIAL | `shared/Config/Badges.luau:3` | All 0 (owner task). |
| 65 | TextChatService.OnIncomingMessage with colored VIP, Rebirth N, DEV tags | DONE | `client/ChatTags.luau:32-43` | |
| 66 | Tags use public `IsVip` and `Rebirths` attributes | DONE | `server/Data/PlayerData.luau:80`; `client/ChatTags.luau:35` | |
| 67 | DEV tag matches the admin list | PARTIAL | `client/ChatTags.luau:24`; `shared/Config/Admin.luau:3` | Reads `Economy.launch.admin_user_ids`, not `ADMIN_USER_IDS`. Use one list. |
| 68 | Formatted Mythic and Secret system messages | PARTIAL | `server/Features/Summon.luau:182`; `client/ChatTags.luau:61` | Server only announces Shiny Secret, so normal Mythic and Secret pulls print nothing. |
| **6. Admin panel and RTBF** | | | | |
| 69 | `ADMIN_USER_IDS` allowlist, Studio auto-allow only in Studio | DONE | `server/AdminQA.luau:30`; `shared/Config/Admin.luau:3` | List is empty; add the owner id. |
| 70 | Server validation via RemoteGuard; strangers dropped and logged | DONE | `server/AdminQA.luau:191`, `:208` | |
| 71 | Grant Amber, Gems, Scrolls, Elixirs | DONE | `server/AdminQA.luau:99` | |
| 72 | Equip any of 30 heroes | DONE | `server/AdminQA.luau:101` | Roster has 30. |
| 73 | Force Rare/Epic/Legendary/Mythic/Secret/Shiny cutscene | DONE | `server/AdminQA.luau:74`; `client/Features/AdminPanel.luau:41` | |
| 74 | Toggle restricted-market simulation | DONE | `server/AdminQA.luau:140`; `server/Data/PlayerData.luau:248` | |
| 75 | Toggle Blood Bloom | MISSING | TODO at `server/AdminQA.luau:180` | Needs a LiveOps setter. |
| 76 | Teleport to hub, zone 1, boss, 150 m | PARTIAL | `server/AdminQA.luau:148-157` | Hub only. Needs a Lane teleport export. |
| 77 | Reset own test profile | DONE | `server/AdminQA.luau:164-167` | Studio only, which is the safe choice. |
| 78 | Panel never visible to normal players | DONE | `client/Features/AdminPanel.luau:114` | Server rechecks every command. |
| 79 | PlayerData key `u_<UserId>` with UserIds tagged | DONE | `server/Data/PlayerData.luau:124`, `:154` | |
| 80 | Leaderboard OrderedDataStores use UserId keys | DONE | `server/Features/Leaderboards.luau:53` | Ordered stores cannot tag UserIds. |
| 81 | All user data keys clean for automated erasure | PARTIAL | `server/DevPerf.luau:122-124` | DevPerf writes `u_<id>_<timestamp>` without UserIds (dev place only). Tag it or key by id alone. |
| 82 | RTBF template registered in Creator Hub | STUDIO-ONLY | `docs/gdd/18-roblox-rules.md:48` | Register `u_{UserId}` for profiles and both boards. |
| **Waves: config, tests, verify, docs** | | | | |
| 83 | Milestone and group config in Economy.json / Events.luau | DONE | `shared/Config/Economy.json:655`; `shared/Config/Events.luau:14` | |
| 84 | Additive, Reconcile-safe schema keys | DONE | `server/Data/DataSchema.luau:117-118` | |
| 85 | SelfTest expansion | PARTIAL | `server/SelfTest.server.luau:40`; `client/Features/PlaytimeView.luau:214` | `PlaytimeView` and `GuideBeams` selfTests are never called; Badges and SoftShutdown have none. |
| 86 | `rojo build` exit 0 | DONE | `default.project.json:192`; run for this audit | |
| 87 | `selene src` 0 errors | DONE | run for this audit: 0 errors | |
| 88 | No legacy wait/spawn/delay | DONE | `server/SoftShutdown.luau:65` uses `task.wait`; grep 0 matches | |
| 89 | Studio backdoor scan, 0 foreign scripts | STUDIO-ONLY | | `script_grep` the open place. |
| 90 | `econ_sim.py --test` and `--parity` pass | DONE | `tools/econ_sim.py:329`; run for this audit | |
| 91 | Playtest: SELFTEST OK, 0 console errors or warnings | STUDIO-ONLY | `server/SelfTest.server.luau:55` | |
| 92 | Playtest: FTUE, claim, invite, admin panel and rejection, chat tags, gamepad, perf | STUDIO-ONLY | | Fix #30, #44, #50 first. |
| 93 | Captures (phone landscape and desktop) of first 10 s, playtime panel, group chest | STUDIO-ONLY | | Chest does not exist yet (#36). |
| 94 | Fix and reverify until green | STUDIO-ONLY | | Open defects above. |
| 95 | Sync docs | PARTIAL | `docs/process/launch-checklist.md:28-33` | "Client work still open" is stale and the badge call-site list is wrong (#63). No GDD note for these systems. |
| 96 | Pre-launch checklist listing every placeholder ID | DONE | `docs/process/launch-checklist.md:9` | Covers groupId, badges, products, maturity, BanningEnabled, pricing, thumbnails. Add the empty admin list. |

## Top 10 gaps by player impact

1. **Claimed playtime rewards still say "Claim"** and the red dot never goes away (#30, #31).
2. **Controller players get no panel focus and no B-to-close** (#50 to #53).
3. **Updates teleport players with no "Updating" message** (#44).
4. **The playtime pill likely overlaps the menu and FTUE prompt on phones, and clutters the first minute** (#32, #16).
5. **Mythic and Secret pulls are not announced in chat** unless Shiny Secret (#68).
6. **The guide is a plain line**, and the shrine target may point at empty ground (#17, #19).
7. **No group chest in the hub** (#36), and the feature is off until `groupId` is set.
8. **No badges are awarded** because every id is 0 (#64).
9. **The friend boost is never shown**, so inviting friends has no visible payoff (#35).
10. **The loader preloads nothing**, so hero and zone textures may pop in (#23).
