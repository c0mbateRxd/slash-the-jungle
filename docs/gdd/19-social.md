# 19 · Social and Viral Systems

Part of the [GDD master](00-master.md). Distilled from [social-2026-12.md](../research/social-2026-12.md) and aligned with [01](01-core-loop.md), [05](05-monetization.md), [06](06-ux-hud-offers.md), [08](08-liveops-events.md), [09](09-tech-architecture.md), [10](10-launch-analytics.md), and [18](18-roblox-rules.md).

## Invites and referral rewards (`SocialService`)

Place the Invite button in the `-15..0 m` hub so it never crowds the `705x338` Galaxy A06 viewport during `+x` vine runs or `7.2`-stud jumps ([06](06-ux-hud-offers.md)). Check `SocialService:CanSendGameInviteAsync(player)` before calling `SocialService:PromptGameInvite(player, experienceInviteOptions)` ([PromptGameInvite](https://create.roblox.com/docs/reference/engine/classes/SocialService/PromptGameInvite)).

| Field / rule | Setting | Source / tag |
|---|---|---|
| `ExperienceInviteOptions.LaunchData` | JSON `{ inviterId = player.UserId }` (under `200` chars) | [invite prompts](https://create.roblox.com/docs/production/promotion/invite-prompts) |
| `ExperienceInviteOptions` extras | `PromptMessage`, optional `InviteUser`, optional `InviteMessageId` (Creator Hub template) | [invite prompts](https://create.roblox.com/docs/production/promotion/invite-prompts) |
| Attribution on join | Read `joinData.ReferredByPlayerId` in `Players.PlayerAdded` via `Player:GetJoinData()` | [referral system](https://create.roblox.com/docs/production/promotion/referral-system) |
| Anti-farm & reward | Store `ReferredBy` in ProfileStore (`u_<UserId>`); grant `50` Gems once per invitee | **[TUNE]**, [18](18-roblox-rules.md) |

Roblox's Friend Referral System unlocks after `1` day live and follows [Community Standards](https://about.roblox.com/community-standards) ([referral system](https://create.roblox.com/docs/production/promotion/referral-system)). Never lock core progression behind invites or send misleading reward claims ([18](18-roblox-rules.md)).

## Experience notifications

`ExperienceNotificationService` (`CanPromptOptInAsync`, `PromptOptIn`, `OptInPromptClosed`) delivers alerts through Open Cloud `POST /cloud/v2/users/{UserId}/notifications` using Creator Hub templates ([ExperienceNotificationService](https://create.roblox.com/docs/reference/engine/classes/ExperienceNotificationService), [Experience Notifications guide](https://create.roblox.com/docs/cloud/guides/experience-notifications)). Only `13+` opted-in accounts can receive them ([Experience Notifications overview](https://create.roblox.com/docs/production/promotion/experience-notifications)), capped at `1` notification per user per day per experience (`429 RESOURCE_EXHAUSTED` above that; [notification rate limits](https://devforum.roblox.com/t/updates-to-notification-rate-limits/3007106)).

V1 skips the external Open Cloud sender and relies on friend invites and the in-server Mega-Pod timer instead. When notifications are added later, trigger the opt-in prompt after a player banks their first boss kill or reaches Zone 2 (`100..200 m`) (`UNVERIFIED`, design judgment).

## Party API and `Player.Presence`

`Player.PartyId` is a non-replicated string (`""` when solo) that fires `GetPropertyChangedSignal("PartyId")` on mid-session changes ([Player.PartyId](https://create.roblox.com/docs/reference/engine/classes/Player/PartyId)). On the server, `SocialService:GetPlayersByPartyId(partyId)` returns connected party members; test with Studio's Party Simulator plugin ([GetPlayersByPartyId](https://create.roblox.com/docs/reference/engine/classes/SocialService/GetPlayersByPartyId)). Because all `12` players share the `-15..0 m` hub and `+x` lane at `z = 0`, `PartyId` lets the client draw a colored overhead party badge without a custom lobby.

`Player.Presence` reports `Enum.PlayerPresence.Loading` or `Connected` inside the current server ([Player.Presence](https://create.roblox.com/docs/reference/engine/classes/Player/Presence)). Wait for `Player.Presence == Enum.PlayerPresence.Connected` before counting a joining friend toward buffs or Mega-Pod participation so slow Android loads on Galaxy A06 do not desync timers (`UNVERIFIED`, engine integration detail). Cross-experience online friends require `Player:GetFriendsOnlineAsync(maxFriends)` (`30` s cache; [GetFriendsOnlineAsync](https://create.roblox.com/docs/reference/engine/classes/Player/GetFriendsOnlineAsync)).

## Friends-in-server bonus and Mega-Pod

The `+10%` Amber per friend bonus (capped at `+30%` at `3` friends, `Economy.json` `friends.coin_bonus_each = 0.1` / `coin_bonus_max = 0.3`) is defined in [02](02-combat-math.md), tracked by `PlayerData` ([09](09-tech-architecture.md)), and logged in `session_start.friends_in_server` ([10](10-launch-analytics.md)). On `PlayerAdded` and `PlayerRemoving`, recalculate each player's count with `Player:GetFriendsInServerAsync()`, falling back to `Player:IsFriendsWithAsync(userId)` instead of deprecated `IsFriendsWith` ([IsFriendsWithAsync](https://create.roblox.com/docs/reference/engine/classes/Player/IsFriendsWithAsync), [in-server friends API](https://devforum.roblox.com/t/full-release-new-apis-to-get-users%E2%80%99-in-gamein-server-friends-lists/5002678)). Show the active bonus as one compact pill (e.g. `+20% (2/3)`) in the hub HUD only so it stays out of the `705x338` lane viewport ([06](06-ux-hud-offers.md)).

The `90` s Mega-Pod co-op escort (`z = 40`, every `15` min **[TUNE]**) is defined in [01](01-core-loop.md), [08](08-liveops-events.md), and [09](09-tech-architecture.md). V1 runs it strictly per-server via `MegaPodState` (`5` Hz) without `MessagingService`, avoiding best-effort cross-server drops ([MessagingService](https://create.roblox.com/docs/reference/engine/classes/MessagingService)). Global admin triggers via `MessagingService` (`600 + 240 * players` messages/min limit) remain `Later`.

## Hub leaderboards and friends views

Register one `OrderedDataStore` in Creator Hub storing integer max meters (`0..500 m` across the `5` zones) so Roblox's native `PlayerList` populates `Here`, `Friends`, and `Global` tabs with zero extra mobile HUD space ([Leaderboards](https://create.roblox.com/docs/players/leaderboards), [OrderedDataStore](https://create.roblox.com/docs/reference/engine/classes/OrderedDataStore)).

| Surface | Key / update rule | Notes |
|---|---|---|
| Native `PlayerList` (`Global` / `Friends`) | `u_<UserId>`, integer value, write on hub bank (`x <= 0`) only | Matches ProfileStore and RTBF ([18](18-roblox-rules.md)); stays within `OrderedWrite` queue (`30` requests; [DataStore limits](https://create.roblox.com/docs/cloud-services/data-stores/error-codes-and-limits)) |
| Hub `SurfaceGui` boards (`z = -7` wall) | Deepest Depth + Top Rebirths, refreshed every `5` min (M4) | Built at `-12..-7 m` ([01](01-core-loop.md), [16](16-map-world.md)) |

## Join-friend flow

V1 relies on Roblox's native party and friend-join flows (`Player.FollowUserId` identifies who a player followed) to route friends into the same `12`-player public server. An in-hub "Join Online Friend" list using `Player:GetFriendsOnlineAsync()` and `TeleportService:GetPlayerPlaceInstanceAsync(userId)` + `TeleportAsync` is deferred past V1 (`UNVERIFIED`, UX assumption). `GetPlayerPlaceInstanceAsync` works only in live servers and fails if the friend is in a reserved server ([GetPlayerPlaceInstanceAsync](https://create.roblox.com/docs/reference/engine/classes/TeleportService/GetPlayerPlaceInstanceAsync)).

## Clip moments for TikTok, Shorts, and Roblox Moments

Short-form simulator clips rely on high-suspense rare-pull reveals with lights, screen shake, and audio stingers ([simulator Shorts formula](https://www.youtube.com/watch?v=8gkUJrfgNlM)). Roblox Moments (`13+` beta) adds an in-app short-form feed where every clip carries a direct "Join" button ([Roblox Moments announcement](https://devforum.roblox.com/t/roblox-moments-a-new-era-of-user-generated-discovery-for-experiences-and-gameplay-is-here/3919813)).

| Moment | What makes it clip-ready | Framing / gating |
|---|---|---|
| Zone boss kill (every `100 m`) | Neon burst, hit-stop, camera punch, weak-point Slam | Boss gates (`y = 0..22` studs) stay in center `60%` band for `9:16` crops (`UNVERIFIED`, [16](16-map-world.md)) |
| Close thorn dodge | `7.2`-stud jump clearing `7`-stud hanging thorns | Arc stays inside center `60%` vertical band (`UNVERIFIED`, [16](16-map-world.md)) |
| Mega-Pod shatter | Shared `12`-player finish and reward burst | Clear of lane HUD buttons ([06](06-ux-hud-offers.md)) |
| Mythic / Secret summon | Reveal lights, shake, stinger, server `Announce` | Respects `Settings.showAnnounce` ([06](06-ux-hud-offers.md), [09](09-tech-architecture.md)) |

`CaptureService` (`StartVideoCaptureAsync` up to `30` s with audio, `PromptShareCapture`; [CaptureService](https://create.roblox.com/docs/reference/engine/classes/CaptureService), [Video Captures API](https://devforum.roblox.com/t/beta-video-captures-api-bring-your-gameplay-moments-to-life/3823116)) waits until the hub and lane backdrop and under-floor geometry are finished so shared clips do not show empty sky (`UNVERIFIED`, creative direction).

## V1 (M5) vs later scope

| Feature | Phase | Owner(s) | Notes |
|---|---|---|---|
| `SocialService:PromptGameInvite` + `ReferredByPlayerId` reward | V1 (M5) | `src/client/Hud.luau`, `src/server/Data/PlayerData.luau`, `src/server/Economy.luau`, `src/shared/Config/Economy.json` | Hub-only button; `LaunchData` under `200` chars; one-time payout |
| `Player.Presence` join gate | V1 (M5) | `src/server/Data/PlayerData.luau`, `src/server/Lane.luau` | Wait for `Connected` before friend buffs or Mega-Pod credit |
| Friends-in-server bonus (`+10%` each, max `+30%`) + hub pill | V1 (M4-M5) | `src/server/Data/PlayerData.luau`, `src/server/Economy.luau`, `src/client/Hud.luau` | Uses `GetFriendsInServerAsync()`; pill hidden in lane |
| Per-server `90` s Mega-Pod co-op event | V1 (M5) | `src/server/MegaPod.luau`, `src/server/Lane.luau`, `src/shared/Remotes.luau` | Server timer + `MegaPodState`; no `MessagingService` |
| `OrderedDataStore` (`u_<UserId>`) + hub `SurfaceGui` boards | V1 (M4) | `src/server/Data/PlayerData.luau`, `src/server/Lane.luau`, Creator Hub | Write on bank only; feeds native `Global`/`Friends` tabs |
| Party overhead badges (`Player.PartyId`) | V1 (M5) or V1.1 | `src/server/Data/PlayerData.luau`, `src/client/Fx.luau` | `GetPlayersByPartyId`; low-cost hub/lane polish |
| Clip-ready Neon FX and `9:16` center framing | V1 (M2-M5) | `src/client/Fx.luau`, `src/client/Camera.luau`, `src/client/Hud.luau` | Boss kills, `7.2`-stud thorn clears, Mega-Pod, rare pulls |
| `ExperienceNotificationService` + Open Cloud sender | Later | `src/client/Hud.luau`, external Open Cloud worker | `13+` only, `1`/day/experience cap |
| In-hub "Join Online Friend" teleport menu | Later | `src/client/Hud.luau`, `src/server/Data/PlayerData.luau` | `GetFriendsOnlineAsync` + `GetPlayerPlaceInstanceAsync` |
| `MessagingService` global admin events | Later | `src/server/LiveOps.luau`, `src/server/MegaPod.luau` | Cross-server sync beyond Open Cloud polling |
| `CaptureService` `30` s auto-clip & Moments share prompts | Later | `src/client/Hud.luau`, `src/client/Fx.luau` | Ships after backdrop and under-floor geometry are complete |
