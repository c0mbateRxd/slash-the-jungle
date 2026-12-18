# Live Ops & Studio Settings Build Reference

Checked: `2026-12-18`. Serves `src/server/LiveOps.luau`, `src/server/MegaPod.luau`, `src/server/Telemetry.luau`, `src/server/Economy.luau`, `src/shared/Config/Events.luau`, and `docs/gdd/08-liveops-events.md` & `09-tech-architecture.md`.

---

## 1. Reading a Schedule from DataStore with Polling and Jitter

| Need | Source (URL) | Type | Trust | Key facts |
|---|---|---|---|---|
| Per-key throughput & experience-wide read budget (`LiveOps.luau`, GDD 08) | [Data Store Error Codes and Limits](https://create.roblox.com/docs/cloud-services/data-stores/error-codes-and-limits) | Official (`2026-12-18`) | High | Read limit per key across all servers: **25 MB/min** (`GetAsync`, `GetVersionAsync`, `GetVersionAtTimeAsync`, `ListVersionsAsync`, `UpdateAsync`). Write limit per key: **4 MB/min**. Throughput rounds up to the next **1 KB** per request. Experience-wide shared read budget: `300 + concurrentUsers * 40` req/min; write budget: `300 + concurrentUsers * 20` req/min. Exceeding limits queues up to **30 requests** per queue before dropping with error codes **301–306**, or throws `KeyThrottled` / `DatastoreThrottled`. |
| 4-second local cache & bypassing cache on poll (`LiveOps.luau`, GDD 08) | [DataStoreGetOptions](https://create.roblox.com/docs/reference/engine/classes/DataStoreGetOptions) & [GlobalDataStore](https://create.roblox.com/docs/reference/engine/classes/GlobalDataStore) | Official (`2026-12-18`) | High | `GlobalDataStore:GetAsync(key, options)` caches values locally on the server for **4 seconds** (subsequent reads within 4 s do not consume budget). For 10-min + 0–120 s jitter polling (`LiveOps/Schedule`), standard `GetAsync("Schedule")` is fine; to force a fresh read on demand, pass `DataStoreGetOptions` with `UseCache: boolean = false`. Always wrap in `pcall` and keep the last good schedule on failure. |
| Data size & key-name limits (`Events.luau`, GDD 08) | [Data Store Error Codes and Limits](https://create.roblox.com/docs/cloud-services/data-stores/error-codes-and-limits) | Official (`2026-12-18`) | High | Max lengths (`string.len()`): DataStore name **50 chars**, key name **50 chars**, scope **50 chars**, value **4,194,304 chars** (4 MB). Keeping `LiveOps/Schedule` under **2 KB** (GDD 08) means 8,000 servers polling every ~11 min read ~1.45 MB/min, well under the 25 MB/min key cap. |

---

## 2. MessagingService Limits and Use for Live Updates

| Need | Source (URL) | Type | Trust | Key facts |
|---|---|---|---|---|
| Cross-server push / live announcements (`LiveOps.luau`, `Announce` remote, GDD 08/09) | [MessagingService](https://create.roblox.com/docs/reference/engine/classes/MessagingService) & [Cross-server messaging](https://create.roblox.com/docs/cloud-services/cross-server-messaging) | Official (`2026-12-18`) | High | `MessagingService:PublishAsync(topic: string, message: Variant): ()` and `MessagingService:SubscribeAsync(topic: string, callback: Function): RBXScriptConnection` (callback receives `{Data, Sent}`). Topic length: **1–80 chars**. Max message size: **1 kB**. Delivery typically arrives in **1–2 seconds**, is **best-effort and not guaranteed** (architect so missed messages are non-critical, e.g., pair with DataStore polling). |
| Per-server and universe rate limits (`LiveOps.luau`, `MegaPod.luau`) | [MessagingService](https://create.roblox.com/docs/reference/engine/classes/MessagingService) | Official (`2026-12-18`) | High | Messages sent per server: `600 + 240 * players` / min. Received per topic: `(40 + 80 * servers)` / min. Received entire game: `(400 + 200 * servers)` / min. Subscriptions per server: `20 + 8 * players`. Subscribe requests per server: **240 req/min**. Wrap both calls in `pcall` and disconnect `RBXScriptConnection` on cleanup. |

---

## 3. Open Cloud DataStore API to Edit a Key Without Publishing

| Need | Source (URL) | Type | Trust | Key facts |
|---|---|---|---|---|
| Editing `LiveOps/Schedule` externally without Studio publish (GDD 08) | [Open Cloud Data Stores](https://create.roblox.com/docs/cloud/guides/data-stores) & [Storage API Reference](https://create.roblox.com/docs/cloud/reference/features/storage) | Official (`2026-12-18`) | High | Base URL: `https://apis.roblox.com`. v2 endpoint to update an existing entry: `PATCH /cloud/v2/universes/{universe_id}/data-stores/{data_store_id}/entries/{entry_id}` (or `/scopes/{scope_id}/entries/{entry_id}`). Creating a new key uses `POST .../entries` (separate permissions from `PATCH`). Auth header: `x-api-key: <key>` (or OAuth 2.0 Bearer). Payload must be JSON-serialized string on the client. |
| Scopes & shared rate-limit budget (GDD 08) | [Data Store Error Codes and Limits](https://create.roblox.com/docs/cloud-services/data-stores/error-codes-and-limits) & [Open Cloud Data Stores](https://create.roblox.com/docs/cloud/guides/data-stores) | Official (`2026-12-18`) | High | Open Cloud v2 shares the exact same experience-wide DataStore budget (`300 + concurrentUsers * 40` reads/min, `300 + concurrentUsers * 20` writes/min) and per-key limits (**25 MB/min** read, **4 MB/min** write). Exceeding limits returns **HTTP 429**. Scope API keys to the specific experience and `LiveOps` data store (`universe-datastores.objects:read`, `universe-datastores.objects:update`). |

---

## 4. MemoryStoreService Limits

| Need | Source (URL) | Type | Trust | Key facts |
|---|---|---|---|---|
| Ephemeral cross-server state / quota planning (`LiveOps.luau`, GDD 08) | [Memory Stores](https://create.roblox.com/docs/cloud-services/memory-stores) | Official (`2026-12-18`) | High | Memory size quota (experience-wide): `64 KB + 1.2 KB * users` (increases immediately on join; **8-day** traceback period before shrinking). API request limit: `1000 + 120 * concurrentUsers` **request units (RU)/min**. Most calls cost **1 RU**; `MemoryStoreSortedMap:GetRangeAsync()` costs **1 RU per returned item** (min 1); `MemoryStoreQueue:ReadAsync()` costs 1 RU per item plus 1 RU every 2 s of `waitTimeout`. |
| Per-structure & per-partition limits | [Memory Stores](https://create.roblox.com/docs/cloud-services/memory-stores) | Official (`2026-12-18`) | High | Single `SortedMap` or `Queue`: max **1,000,000 items** and **100 MB** total size. Sorted maps and queues live on a single partition (throttling begins ~**30,000 RU/min** per partition). `MemoryStoreHashMap` shards across partitions with per-key limits of ~**5,000 write RU/min** and ~**15,000 read RU/min**. |

---

## 5. Redeem-Code Systems (Patterns and Pitfalls)

| Need | Source (URL) | Type | Trust | Key facts |
|---|---|---|---|---|
| `RedeemCode` RemoteFunction & `RedeemedCodes` save schema (GDD 08, GDD 09) | [GlobalDataStore](https://create.roblox.com/docs/reference/engine/classes/GlobalDataStore) & [Data Store Error Codes and Limits](https://create.roblox.com/docs/cloud-services/data-stores/error-codes-and-limits) | Official (`2026-12-18`) | High | Store redeemed codes per player (`RedeemedCodes = {[code] = true}` in ProfileStore) rather than in a single global DataStore key—global limited-use counters hit the **4 MB/min** per-key write limit and `KeyThrottled` errors during code drops. Validate `typeof(code) == "string"`, trim whitespace, and normalize with `string.upper()`. Check expiration against `workspace:GetServerTimeNow()`. |
| Rate-limiting, race conditions & save-before-grant pitfalls (GDD 09) | [DevForum / Community patterns](https://create.roblox.com/docs/cloud-services/data-stores/error-codes-and-limits) | Community / Official (`2026-12-18`) | Medium | Pitfalls: (1) Unthrottled `RemoteFunction` calls yield and exhaust server queues—enforce per-player cooldown (**1 per 2 s** in GDD 09). (2) Double-redeem race: mark `RedeemedCodes[code] = true` in the player's active session *before* yielding or granting rewards, and never trust client-supplied reward amounts. |

---

## 6. Badges (`BadgeService`) Limits

| Need | Source (URL) | Type | Trust | Key facts |
|---|---|---|---|---|
| Awarding & checking milestone badges (`Economy.luau` / `Lane.luau`, GDD 09) | [BadgeService](https://create.roblox.com/docs/reference/engine/classes/BadgeService) & [Badges Guide](https://create.roblox.com/docs/production/publishing/badges) | Official (`2026-12-18`) | High | Use `BadgeService:AwardBadgeAsync(userId: User, badgeId: int64): boolean` on the server (`AwardBadge` is deprecated). Requirements: player connected, does not already own the badge, place belongs to experience, and badge `IsEnabled == true` (check via `BadgeService:GetBadgeInfoAsync(badgeId)`). Check ownership with `BadgeService:UserHasBadgeAsync(userId, badgeId): boolean`. |
| Rate limits & error handling | [BadgeService](https://create.roblox.com/docs/reference/engine/classes/BadgeService) | Official (`2026-12-18`) | High | Rate limit for `AwardBadgeAsync`: `50 + 35 * [number of users]` per minute. Always wrap `GetBadgeInfoAsync`, `UserHasBadgeAsync`, and `AwardBadgeAsync` in `pcall`, cache `GetBadgeInfoAsync` results at server startup, and avoid calling `UserHasBadgeAsync` in tight loops on join. |

---

## 7. Experience Events / Updates Announcements

| Need | Source (URL) | Type | Trust | Key facts |
|---|---|---|---|---|
| Promoting weekly updates & recurring events (GDD 08) | [Experience Events and Updates](https://create.roblox.com/docs/production/promotion/experience-events) | Official (`2026-12-18`) | High | Managed under Creator Dashboard → **Engagement → Events & Updates**. Max **10 ongoing or upcoming events** per experience. Requires **Manage experience events** (or legacy *Edit experiences*) permission. Use a unique event thumbnail (distinct from main experience thumbnail) to boost engagement; opted-in players receive stream/push notifications when the event starts. |
| Update announcements & personalized notifications (GDD 08) | [Experience Events and Updates](https://create.roblox.com/docs/production/promotion/experience-events) & [Experience Notifications](https://create.roblox.com/docs/production/promotion/experience-notifications) | Official (`2026-12-18`) | High | **Update announcements** (sent via Creator Dashboard): max **60 characters**, limited to **once every 3 days**. **Experience Notifications** (Open Cloud `UserNotification` to opted-in users age **13+**): string templates created in Creator Dashboard (max **99 characters**), throttled to **1 notification per user per day** per experience; must be personalized/actionable (no generic ads). |

---

## 8. Roblox Update-Cadence Best Practice

| Need | Source (URL) | Type | Trust | Key facts |
|---|---|---|---|---|
| Weekly Saturday update cadence & naming rules (GDD 08) | [Content Updates](https://create.roblox.com/docs/production/game-design/content-updates) & [Publish Games and Places](https://create.roblox.com/docs/production/publishing/publish-games-and-places) | Official (`2026-12-18`) | High | Official guidance recommends a **predictable routine** built on **existing gameplay systems** (art/config variants such as new heroes, zones, or cosmetics requiring minimal new code) rather than full-system rewrites. Tie releases to themes/seasons. Keep the core experience name consistent in Creator Dashboard; avoid frequent full renames or keyword-stuffed titles, which hurt search/recommendation discoverability. |

---

## 9. Studio Settings That Rojo Cannot Set and How to Set Them

| Need | Source (URL) | Type | Trust | Key facts |
|---|---|---|---|---|
| `Players.MaxPlayers = 12` (GDD 09 Performance) | [Players.MaxPlayers](https://create.roblox.com/docs/reference/engine/classes/Players) & [Rojo Project Format](https://rojo.space/docs/v7/project-format/) | Official (`2026-12-18`) | High | `Players.MaxPlayers` (`int`, `ReadWrite`) has `"serialization": {"can_load": false, "can_save": false}`. Because it does not serialize to `.rbxl`/`.rbxlx` files, Rojo cannot set it via `$properties`. **How to set:** Creator Dashboard → Creations → Experience → Places → Place Settings → **Max Players** (or Studio **Home → Game Settings → Places → Edit**). |
| Avatar R15 & default body scales (GDD 09 Movement) | [Avatar Settings](https://create.roblox.com/docs/studio/avatar-settings) | Official (`2026-12-18`) | High | Official docs warn: *"Avatar Settings modifies underlying game defaults that are not visible outside of the settings interface or accessible with scripts."* Rojo cannot sync these cloud/Studio-UI defaults. **How to set:** Open place in Studio → **File → Avatar Settings** (or **Avatar** tab → **Avatar Settings**) → set rig to **R15** and lock default body scales, then **Publish to Roblox**. |
| `Workspace.PlayerScriptsUseInputActionSystem` (GDD 09 Movement) | [Workspace](https://create.roblox.com/docs/reference/engine/classes/Workspace) | Official (`2026-12-18`) | High | `Workspace.PlayerScriptsUseInputActionSystem` (`Enum.RolloutState`: `Default`, `Disabled`, `Enabled`) has `"security": {"read": "RobloxScriptSecurity", "write": "RobloxScriptSecurity"}` (`can_load: true, can_save: true`). Scripts cannot write it at runtime, and Studio Property/Rojo checklist verification is needed. **How to set:** Select `Workspace` in Studio Explorer → Properties → set `PlayerScriptsUseInputActionSystem` to `Enabled`. |

---

## Gaps

- **Official Roblox "Redeem Code" guide:** Roblox does not publish a single dedicated official doc page for promo/redeem-code systems; patterns and pitfalls above are synthesized from official DataStore limits/error docs and established community/DevForum RemoteFunction practices (**UNVERIFIED** against a single official Roblox code-redemption blueprint).
- **Exact Rojo non-serializable property matrix:** `rojo.space` documents `$properties` syntax but does not maintain an exhaustive list of every Roblox cloud-only property; individual properties were verified against Roblox's Engine API `serialization` metadata (`can_load` / `can_save` / `RobloxScriptSecurity`) instead.
- **Exact `BadgeService:UserHasBadgeAsync` / `GetBadgeInfoAsync` separate rate formulas:** The `BadgeService` reference explicitly states `50 + 35 * [number of users]` per minute on `AwardBadgeAsync`; whether `UserHasBadgeAsync` and `GetBadgeInfoAsync` share that exact pool or have separate per-method caps is **UNVERIFIED** on the reference page.
