# Launch checklist

Server systems added for launch: `SoftShutdown`, `Badges`, `Features/Playtime`. Numbers live in `Economy.json` under `launch` (all **[TUNE]**).

## Placeholders to fill before launch

| Placeholder | Where | Value now |
|---|---|---|
| Group id for the group chest | `src/shared/Config/Events.luau` `groupId` | 0 (chest disabled) |
| 10 badge ids | `src/shared/Config/Badges.luau` | all 0 (awards skipped) |
| Game pass and developer product ids | `src/shared/Config/Products.luau` | check for 0 / missing entries |
| `Players.BanningEnabled` | Studio: Explorer > `Players` > Properties, tick it, then publish (not an `Economy.json` key). Off means `BanAsync` fails and cheaters are only kicked | not confirmed |
| Maturity questionnaire | Creator Hub, experience settings | not done |
| Regional pricing | Creator Hub, monetization | not done |
| Thumbnails and icon | Creator Hub | not done |
| `dev_perf.place_id` | `Economy.json` | confirm it is the live place |

## Badge call sites

`Badges.award(player, key)` is called where each event happens (the 10 s poll of saved data in `Badges.luau` is still there as a backstop):

- [x] `first_delve`, `depth_150`: Lane
- [x] `first_boss`, `zone2_boss`: Lane boss kill (also `Lane.onBossKill` in Badges)
- [x] `first_rebirth`: Economy.rebirth
- [x] `first_mythic`, `first_secret`: Summon roll
- [x] `first_pet`: Pets.buy
- [x] `full_plots`: BasePlots.place, every plot filled. The poll still awards it once every plot is only unlocked.
- [x] `session_60m`: Playtime, active time. The poll still awards it on time since join, idle included.

## Client work still open

- `SoftShutdown` remote (server to client, one string): show a full-screen overlay with that text.
- `ClaimPlaytime(index 1..6)` and `ClaimGroupChest()` remotes: UI to fire them. State keys pushed: `PlaytimeActiveS`, `PlaytimeClaimed` (`day` plus `"1".."6"`), `GroupChestClaimed`, and the reward currencies.

## Soft shutdown

- Runs only on published servers. `Bootstrap` calls `SoftShutdown.onClose()` first in `BindToClose`, then releases profiles as before.
- A reserved server that is not private (`PrivateServerOwnerId == 0`) sends arrivals carrying the `softShutdown` teleport flag back to a public server after `return_delay_s`.
- `PlayerData` no longer kicks on session end while `ProfileStore.IsClosing`, so the teleport is not cut off.
- Test only in a published place with two or more players (Studio cannot teleport). Not tested here.

## RTBF (right to be forgotten)

- Profile key stays `u_<UserId>`; `PlayerData` calls `profile:AddUserId(player.UserId)` (ProfileStore's `SetUserIds`).
- `Leaderboards` OrderedDataStore keys are `u_<UserId>` for both boards. OrderedDataStore has no user-id tagging, so a deletion request means `RemoveAsync("u_<UserId>")` on `BestDepth` and `Rebirths`.
- The `AntiCheatKicks` DataStore keeps recent kick times under `u_<UserId>` (tagged with the user id). A deletion request means `RemoveAsync("u_<UserId>")` there too.
- Nothing else is keyed by name or a random id.

## Schema

`SCHEMA_VERSION` is 3: adds `GroupChestClaimed` and `PlaytimeClaimed`. Reconcile fills both; no migration step.
