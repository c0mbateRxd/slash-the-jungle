# Server authority and anti-exploit: build reference shelf

All pages opened 2026-12-18; dates below are each page's own stamp. "Official" means create.roblox.com (Roblox-authored). Trust: high for official docs, medium for known developers' community posts, low for repos (0 stars; API metadata only, code not read). Quotes are verbatim. `Serves` names our module or GDD section.

## 1. Server authority baseline

| Need | Source (URL) | Type | Trust | Key facts |
|---|---|---|---|---|
| Never trust the client | https://create.roblox.com/docs/scripting/security/security-tactics | official, updated 2026-12-17 | high | "all critical logic must be validated server-side or run exclusively on the server"; exploiters "Fire or invoke RemoteEvents and RemoteFunctions at any frequency with arbitrary arguments". Serves GDD 09 rule 2. |
| Why serverX exists | https://create.roblox.com/docs/scripting/security/network-ownership | official | high | "Server authority is currently in beta and will be released soon"; it "moves physics simulation and movement validation entirely to the server", where "a client can never report its own position or state"; `AuthorityMode.Server = 0`, `Automatic = 1`. Serves GDD 02, `Lane.luau`. |
| Escalation | https://create.roblox.com/docs/scripting/security/server-side-detection | official | high | "Silent logging", "Quiet mitigation", "Temporary restrictions", "Visible enforcement"; "rubber-band them back... instead of kicking them immediately". Serves our kick rule and `cut_reject` telemetry. |

## 2. Validating client-reported position and hits

| Need | Source (URL) | Type | Trust | Key facts |
|---|---|---|---|---|
| Speed model | https://create.roblox.com/docs/scripting/security/network-ownership | official | high | "Simple distance-over-time calculations may suffice for competitive shooters but fail in physics-intensive games"; "averaging over time"; "leaky bucket-style accumulators"; "projecting movement onto specific planes (e.g., XZ...)"; "explicit exemption systems" for teleports. Serves GDD 02 `serverX`, grace. |
| Concrete server loop | https://devforum.roblox.com/t/a-guide-to-making-proper-anti-exploits/1606949 | community, Reapimus, 2021-12-30, updated 2022-05-21 | medium | `speed = distance/time`; Y dropped by `Vector3.new(1, 0, 1)`; "if speed > character.Humanoid.WalkSpeed + THRESHOLD"; margin "24-28" for max "16"; reset to last checked position. |
| Swing and Slam checks | https://devforum.roblox.com/t/a-guide-to-making-proper-anti-exploits/1606949 | community, same post | medium | Check `(playerPosition - targetPosition).Magnitude`, `os.clock() - lastAttack`, facing; "absolutely DO NOT trust the client or create a completely client-sided anti-exploit". Serves `Combat.luau`, `CutBatch`, `Slam`. |
| Shot/hit validation | https://create.roblox.com/docs/scripting/security/client-server-boundary | official | high | "near the player's character on the server", "no static obstructions between", "Track when the player last fired their weapon". Serves `Slam {x}` within 1 m, `CollectPod {index}` within 1.5 m. |

## 3. Rate limits and token buckets

| Need | Source (URL) | Type | Trust | Key facts |
|---|---|---|---|---|
| Engine ceiling | https://create.roblox.com/docs/en-us/reference/engine/classes/RemoteEvent.md | official API, updated 2026-12-18T01:11:11Z | high | "approximately 500 requests per second, per client. This limit is shared among all remote events of the same type"; both remote types. Our 5/s `default_remote_per_s` sits well under it. |
| Token bucket | https://create.roblox.com/docs/scripting/security/client-server-boundary | official | high | "A robust and common approach for rate limiting is the token bucket algorithm"; `TokenBucket.new(capacity, windowSeconds)`, `:allow(userId)`; "TokenBucket.new(5, 10)... allows bursts of up to 5 requests and refills one token every two seconds"; "clear the user's bucket data when they leave"; "never rely solely on a client-sided rate limit". Serves `Lane.consumeSwingToken`. |

## 4. RemoteEvent versus UnreliableRemoteEvent

| Need | Source (URL) | Type | Trust | Key facts |
|---|---|---|---|---|
| Delivery guarantees | https://create.roblox.com/docs/scripting/events/remote | official | high | "RemoteEvents are reliable and ordered", retransmit on loss, ordered across instances, excess processed later; "UnreliableRemoteEvents guarantee neither delivery nor order", excess dropped. For order: "include a timestamp or sequence number... ignore messages older than the latest one". Serves `State` versus lane state. |
| Payload ceiling | https://create.roblox.com/docs/reference/engine/classes/UnreliableRemoteEvent/FireServer | official API | high | "Has a 1000 byte limit to the payload of the event. Events with larger payloads are dropped"; `FireClient`, `FireAllClients`, `FireServer`. Serves small `LaneDelta`. |

## 5. Payload type checking

| Need | Source (URL) | Type | Trust | Key facts |
|---|---|---|---|---|
| Validation layers | https://create.roblox.com/docs/scripting/security/client-server-boundary | official | high | "Context/permission validation", "Type and structure validation", "Value validation"; `if typeof(partColor) ~= "Color3" or typeof(partPosition) ~= "Vector3" then return end`. Serves all GDD 09 handlers. |
| NaN and infinity | https://create.roblox.com/docs/scripting/security/client-server-boundary | official | high | "typeof(NaN) is 'number'" and "fails all standard comparisons"; "Use math.isfinite() to detect and reject them"; "NaN ~= NaN is the only way to detect it" for a Vector3. Serves currency/count values before `round3` and `>=`. |
| What survives the wire | https://create.roblox.com/docs/scripting/events/remote | official | high | Non-string indices "are automatically converted to strings"; functions arrive `nil`; "do not pass a mixed table of numeric and string keys"; "avoid nil values for any index"; metatables lost; non-replicated instances `nil`. Serves `CutBatch`, `SetSquad`, `ClientEvent`. |
| Data writes | https://create.roblox.com/docs/scripting/security/client-server-boundary | official | high | "Instance values cannot be serialized into a DataStore"; "Table indices cannot be NaN or nil"; sanitize with `utf8.len()`; "Infinite/NaN number exploits -1/0, 0/0, or math.huge". Serves `PlayerData.luau`, `RedeemCode`, `UpdateSetting`. |

## 6. Network ownership of characters

| Need | Source (URL) | Type | Trust | Key facts |
|---|---|---|---|---|
| APIs and defaults | https://create.roblox.com/docs/physics/network-ownership | official | high | "By default, the server retains ownership of any BasePart" and "the server always owns anchored BaseParts"; clients get nearby unanchored parts by `Character` proximity; `SetNetworkOwner(playerInstance?: Player)`, `SetNetworkOwnershipAuto()`, `GetNetworkOwner(): Instance`. Serves the plane part. |
| What a cheater can do | https://create.roblox.com/docs/scripting/security/network-ownership | official | high | "Teleport to any position"; "Exploiters can set their Humanoid WalkSpeed to any value"; "replicating Inf or NaN components in CFrames"; flinging; "Roblox cannot verify physics calculations when a client has ownership over a BasePart". Serves server-only `serverX` and WalkSpeed. |
| Touched is untrusted | https://create.roblox.com/docs/physics/network-ownership | official | high | "BasePart.Touched events are tied to network ownership... a client can fire Touched events on a BasePart it owns and send it to the server, even if the server doesn't see it touch anything." Serves portal debounce and pod collection. |

## 7. Workspace:GetServerTimeNow and UTC timing

| Need | Source (URL) | Type | Trust | Key facts |
|---|---|---|---|---|
| One shared clock | https://create.roblox.com/docs/reference/engine/classes/Workspace | official API | high | `Workspace:GetServerTimeNow(): double`; "monotonic; its value will never decrease"; "moves at the same rate as the local clock to within 0.6%"; "Thread Safety: Safe"; a disconnected client throws; "not suitable for things like timed rewards, as it is not secure". Client shows timers, server grants. Serves GDD 09 `State`. |
| Avoid local clocks | https://create.roblox.com/docs/reference/engine/datatypes/DateTime and https://create.roblox.com/docs/reference/engine/classes/Workspace | official | high | "users can easily disable sync behavior and set the system time to anything... use Workspace:GetServerTimeNow() instead"; `DistributedGameTime` is "currently not 'Distributed'"; "Developers should not rely on the above behavior". |

## 8. Heartbeat timing

| Need | Source (URL) | Type | Trust | Key facts |
|---|---|---|---|---|
| Server loop and phases | https://create.roblox.com/docs/reference/engine/classes/RunService | official API | high | `RunService.Heartbeat(deltaTime: double)`: "fires every frame, after the physics simulation has completed"; deltaTime "The time (in seconds) that has elapsed since the previous frame"; "commonly used for periodic tasks"; `PreSimulation` replaced `Stepped`, `PreRender` replaced `RenderStepped` and is client-only. Serves hazards, `serverX`, Mega-Pod. |
| Camera binding | https://create.roblox.com/docs/reference/engine/classes/RunService | official API | high | `BindToRenderStep(name: string, priority: int, function: Function)`, client only; "Player Input: 100", "Camera Controls: 200"; `Enum.RenderPriority.Camera.Value - 1`. |
| Fixed-step option | https://create.roblox.com/docs/reference/engine/classes/RunService | official API | high | `BindToSimulation(function, frequency?: StepFrequency, priority?: int)`, default `StepFrequency.Hz60`, priority 2000, needs `Workspace.UseFixedSimulation`; "The Roblox simulation pipeline runs at 60 Hz"; avoid for "actions that must occur exactly once, such as network replication". Future only. |

## 9. Community posts and open-source modules

| Need | Source (URL) | Type | Trust | Key facts |
|---|---|---|---|---|
| Anti-exploit guide | https://devforum.roblox.com/t/a-guide-to-making-proper-anti-exploits/1606949 | community, 2021-12-30 | medium | Speed, teleport, noclip, fly, melee checks; "Solution 2" uses `if playerData[player].Money >= prices[item] then`. |
| Remote hardening thread | https://devforum.roblox.com/t/best-way-to-protect-remoteevents-against-exploiters/1314739 | community, 2021-06-26, last post 2025-05-17 | medium | "never trust a remote event, do your sanity checks"; "loop over ReplicatedStorage and rapid-fire all the remotes"; "decoy events... 'GrantCoinsEvent'"; client "passcodes" are readable and rejected. |
| Token bucket module | https://github.com/Kelvarion/roblox-remote-rate-limiter-example | repo, MIT, 0 stars, 2026-12-11 | low | "Tested Luau example: token-bucket rate limiter and argument guard for Roblox RemoteEvents." |
| Strict limiter | https://github.com/2328312928-commits/roblox-rate-limiter | repo, MIT, 0 stars, 2026-10-24 | low | "Tiny, tested --strict token-bucket rate limiter for Roblox (Luau). Stop RemoteEvent spam in one line." |
| O(1) limiter | https://github.com/Jeremy84100/RateLimiter | repo, MIT, 0 stars, 2026-04-17 | low | "Hardened, zero-allocation O(1) RateLimiter engine for Roblox"; topics anti-exploit, ratelimit. |

## 10. Known exploit patterns for simulators

| Need | Source (URL) | Type | Trust | Key facts |
|---|---|---|---|---|
| Remote spam | https://create.roblox.com/docs/scripting/security/security-tactics and https://devforum.roblox.com/t/best-way-to-protect-remoteevents-against-exploiters/1314739 | official plus community | high/medium | Arbitrary rate and arguments; "loop over ReplicatedStorage and rapid-fire all the remotes"; engine ~500/s, ours 5/s. Serves `Remotes.luau`. |
| Teleport and speed | https://create.roblox.com/docs/scripting/security/network-ownership and https://devforum.roblox.com/t/a-guide-to-making-proper-anti-exploits/1606949 | official plus community | high/medium | "Teleport to any position", WalkSpeed set locally, Inf/NaN CFrames; XZ `distance/time`, snap back. Serves GDD 02 grace and 6 m drift correction. |
| Faked interactions | https://create.roblox.com/docs/scripting/security/client-server-boundary | official | high | "Trigger client-initiated events such as Touched events or ProximityPrompt activations at any range or frequency"; "Enabled, MaxActivationDistance, and RequiresLineOfSight can be silently changed on the client". |
| Currency manipulation | https://create.roblox.com/docs/scripting/security/client-server-boundary and https://devforum.roblox.com/t/a-guide-to-making-proper-anti-exploits/1606949 | official plus community | high/medium | Negative amount "could give themselves free money"; NaN passes type and range checks; `math.isfinite()` then server balances. Serves `Economy.luau`, `Summon.luau`, `round3`, `>=`. |
| Probing and decompilation | https://create.roblox.com/docs/scripting/security/server-side-detection and https://create.roblox.com/docs/scripting/security/access-control | official | high | "A honeypot is a RemoteEvent or RemoteFunction that appears legitimate to an exploiter but is never used by any of your legitimate client scripts"; "Any LocalScript, Script with RunContext::Client, or ModuleScript can be decompiled". Serves `Remotes.luau`; no client-side secrets. |

## Gaps

- No official page gives a fixed speed tolerance; docs say tune per game. `1.15`, 3 m reach slack, 5 m kick slack and 0.5 s average are project choices, not sourced.
- Server authority has no release date, only "will be released soon" (2026-12-18). `Workspace.AuthorityMode` in a live place is UNVERIFIED.
- The ~500/s throttle is "approximately"; no burst curve or bucket size published. UNVERIFIED.
- `UnreliableRemoteEvent` has no API to measure serialized payload; docs only warn compression distorts byte counts.
- Repo code was not read; all three have 0 stars and no community validation.
- No DevForum post by Roblox staff on `GetServerTimeNow` or token buckets was found; official docs used instead.
- Exact ownership timing on spawn, and whether engine-generated `Touched` from an owned part is range-checked, are UNVERIFIED.
