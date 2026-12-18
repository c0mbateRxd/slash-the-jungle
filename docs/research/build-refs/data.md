# Build Reference: Data Persistence, Monetization & Attribute Replication

Date checked: `2026-12-18`. All sources verified against `MadStudioRoblox/ProfileStore` (`v1.0.3`), Roblox Creator Hub (`create.roblox.com/docs`), and GDD requirements in [09-tech-architecture.md](docs/gdd/09-tech-architecture.md) and [13-toolchain.md](docs/gdd/13-toolchain.md).

---

## 1. ProfileStore 1.0.3 (loleris / MadStudioRoblox)

| Need | Source (URL) | Type | Trust | Key facts |
|---|---|---|---|---|
| Single ModuleScript install & license (`src/server/Data/ProfileStore.luau`, GDD 09 & 13) | https://github.com/MadStudioRoblox/ProfileStore (`wally.toml`, `ProfileStore.luau`) | Repo (Apache-2.0, 385 stars, `v1.0.3`) | High | Self-contained single file `ProfileStore.luau` (`[dependencies]` empty in `wally.toml`); copy directly into `src/server/Data/ProfileStore.luau`. Exposes `ProfileStore.IsClosing` (`bool`), `IsCriticalState` (`bool`), `DataStoreState` (`"NotReady" \| "NoInternet" \| "NoAccess" \| "Access"`), and signals `OnError(msg, store_name, key)`, `OnOverwrite(store_name, key)`, `OnCriticalToggle(is_critical)`. |
| Store creation & template (`DataSchema.luau`, `PlayerData.luau`, GDD 09) | https://github.com/MadStudioRoblox/ProfileStore/blob/main/docs/api.md#new | Repo docs (Apache-2.0, 385 stars) | High | `ProfileStore.New(store_name: string, template?: table) -> ProfileStore`. Deep-copies `template` into `Profile.Data` when no data was saved previously. `ProfileStore.Mock` mirrors all methods on an isolated in-memory store for Studio testing. `ProfileStore.SetConstant(name, value)` tunes `AUTO_SAVE_PERIOD` (300 s), `LOAD_REPEAT_PERIOD` (10 s), `ASSUME_DEAD` (630 s), `START_SESSION_TIMEOUT` (120 s). |
| Session start & `Cancel`/`Steal` options (`PlayerData.start`, GDD 09) | https://github.com/MadStudioRoblox/ProfileStore/blob/main/docs/api.md#startsessionasync | Repo docs (Apache-2.0, 385 stars) | High | `ProfileStore:StartSessionAsync(profile_key: string, params?: { Cancel: (() -> boolean)?, Steal: boolean? }) -> Profile?`. Returns `nil` on conflict/failure (kick player). Passing `Cancel` disables default 120 s timeout; return `true` if `player.Parent ~= Players` so the lock is not held after disconnect. `Steal = true` bypasses session locks (debug only, never for normal player loads). |
| Active session check, data & reconciliation (`PlayerData.luau`, `DataSchema.luau`, GDD 09) | https://github.com/MadStudioRoblox/ProfileStore/blob/main/docs/api.md#data | Repo docs (Apache-2.0, 385 stars) | High | `Profile.Data` (`table`), `Profile.Key` (`string`), `Profile.Session` (`{PlaceId: number, JobId: string}?`), `Profile.FirstSessionTime` (`number`), `Profile.SessionLoadCount` (`number`), `Profile.KeyInfo` (`DataStoreKeyInfo`). `Profile:IsActive() -> boolean`: mutations to `Profile.Data` are guaranteed to save only while `true` (do not yield between check and write). `Profile:Reconcile()` fills missing keys from `template`. `Profile:AddUserId(userId)` / `RemoveUserId(userId)` attaches GDPR UserIds. |
| Session end & lifecycle signals (`PlayerData.luau`, `Bootstrap.server.luau`, GDD 09) | https://github.com/MadStudioRoblox/ProfileStore/blob/main/docs/api.md#endsession | Repo docs (Apache-2.0, 385 stars) | High | `Profile:EndSession()` stops auto-save and performs final save. `Profile.OnLastSave:Connect(fn(reason: "Manual" \| "External" \| "Shutdown"))` fires right before the final save (not guaranteed on hard crash). `Profile.OnSessionEnd:Connect(fn())` fires after `EndSession()`, session steal, or shutdown—stop mutating `Profile.Data` and kick if still in server. |
| Manual save & save lifecycle signals (`PlayerData.saveAndWait`, GDD 09) | https://github.com/MadStudioRoblox/ProfileStore/blob/main/docs/api.md#save | Repo docs (Apache-2.0, 385 stars) | High | **Confirmed in `v1.0.3`:** both `Profile.OnSave` and `Profile.OnAfterSave` exist. `Profile:Save()` triggers an immediate `:UpdateAsync()` save while `IsActive()`. `Profile.OnSave` fires right before auto-save, `Save()`, or final save. `Profile.OnAfterSave(last_saved_data)` fires after `:UpdateAsync()` completes and updates `Profile.LastSavedData` (read-only `table`) and `Profile.KeyInfo`. |
| Cross-server / offline messaging (`LiveOps` / future gifting, GDD 09) | https://github.com/MadStudioRoblox/ProfileStore/blob/main/docs/api.md#messageasync | Repo docs (Apache-2.0, 385 stars) | High | `ProfileStore:MessageAsync(profile_key: string, message: table) -> boolean`: sends critical persistent message regardless of online state (costs 1 `UpdateAsync` to send + 1 `UpdateAsync` on receiver). `Profile:MessageHandler(fn(message, processed))`: call `processed()` to acknowledge; unacknowledged messages redeliver across sessions. `ProfileStore:GetAsync(key, version?)` reads without starting a session (pair with `Profile:SetAsync()` to overwrite). |

---

## 2. Official Receipt Pattern with ProfileStore

| Need | Source (URL) | Type | Trust | Key facts |
|---|---|---|---|---|
| `MarketplaceService.ProcessReceipt` contract (`Receipts.luau`, GDD 09) | https://create.roblox.com/docs/reference/engine/classes/MarketplaceService#ProcessReceipt | Official docs (checked 2026-12-18) | High | Server-only callback (`MarketplaceService.ProcessReceipt = fn(receiptInfo)`). `receiptInfo` includes `PlayerId`, `ProductId`, `PurchaseId`. Must return `Enum.ProductPurchaseDecision`: `PurchaseGranted` (`1`, closes receipt) or `NotProcessedYet` (`0`, keeps receipt pending for retry on rejoin or next purchase). Never grant from client or `PromptProductPurchaseFinished`. |
| ProfileStore `PurchaseIdCache` + `LastSavedData` wait pattern (`Receipts.luau`, `PlayerData.saveAndWait`, GDD 09) | https://github.com/MadStudioRoblox/ProfileStore/blob/main/docs/devproducts/index.md | Repo docs (Apache-2.0, 385 stars) | High | Official ProfileStore pattern stores a bounded `PurchaseIdCache` array in `Profile.Data` (GDD 09 uses cap `50`, FIFO `table.remove(cache, 1)`). If `Player` is in-game, wait while `profile == nil and player.Parent == Players`. If `purchaseId` is not in `Profile.Data.PurchaseIdCache`, grant in `pcall`, insert `purchaseId`, then call `Profile:Save()` and wait on `Profile.OnAfterSave:Wait()` until `purchaseId` appears in `Profile.LastSavedData.PurchaseIdCache` (GDD 09 caps wait at `15 s`). Return `PurchaseGranted` only once confirmed in `LastSavedData`, else `NotProcessedYet` if session ends or times out. |

Short pattern snippet (≤ 5 lines):
```lua
if table.find(profile.LastSavedData.PurchaseIdCache, purchaseId) then
    return Enum.ProductPurchaseDecision.PurchaseGranted
end
profile:Save()
profile.OnAfterSave:Wait()
```

---

## 3. DataStoreService Limits (2026), BindToClose & UpdateAsync vs SetAsync

| Need | Source (URL) | Type | Trust | Key facts |
|---|---|---|---|---|
| Requests-per-minute formulas (`PlayerData.luau`, `Receipts.luau`, `LiveOps.luau`, GDD 09) | https://create.roblox.com/docs/cloud-services/data-stores/error-codes-and-limits | Official docs (checked 2026-12-18) | High | **Per-server (`numPlayers`):** `StandardRead` (`GetAsync`, `GetVersionAsync`, `GetVersionAtTimeAsync`, `UpdateAsync`) = `60 + numPlayers × 40`/min; `StandardWrite` (`SetAsync`, `IncrementAsync`, `UpdateAsync`) = `60 + numPlayers × 40`/min; `StandardRemove` = `60 + numPlayers × 40`/min; `StandardList` = `5 + numPlayers × 2`/min. **Experience-wide (shared with Open Cloud, `concurrentUsers`):** Read = `300 + concurrentUsers × 40`/min; Write = `300 + concurrentUsers × 20`/min; List = `300 + concurrentUsers × 2`/min; Remove = `300 + concurrentUsers × 40`/min. Check live budget via `DataStoreService:GetRequestBudgetForRequestType(enum)`. |
| Per-key throughput, value size & queue limits (`DataSchema.luau`, `LiveOps.luau`, GDD 09) | https://create.roblox.com/docs/cloud-services/data-stores/error-codes-and-limits | Official docs (checked 2026-12-18) | High | **Per-key throughput (60 s rolling window across all servers):** Read = `25 MB/min`; Write (`SetAsync`, `IncrementAsync`, `UpdateAsync`, `RemoveAsync`) = `4 MB/min` (`DatastoreThrottled` / `KeyThrottled` on exceed). **Size limits:** DataStore name, key name, and scope max `50` chars each; serialized value max `4,194,304` chars/bytes (`4 MB`, measurable with `#HttpService:JSONEncode(data)`). **Metadata:** key `50` chars, value `250` chars, total `300` chars. **Queue:** max `30` requests per queue type; overflow drops requests with errors `301`–`306`. |
| `UpdateAsync` vs `SetAsync` & read cache (`PlayerData.luau`, `LiveOps.luau`, GDD 09) | https://create.roblox.com/docs/reference/engine/classes/GlobalDataStore | Official docs (checked 2026-12-18) | High | `SetAsync(key, value)` overwrites unconditionally (unsafe under multi-server concurrency). `UpdateAsync(key, transformFn)` performs an atomic read-modify-write; `transformFn` **cannot yield** and returning `nil` cancels the write. `GetAsync()` uses a `4 s` local cache (cached reads do not consume budget; `SetAsync`/`UpdateAsync` update the cache immediately and reset the 4 s timer). ProfileStore uses `UpdateAsync` internally. |
| `BindToClose` shutdown rules (`Bootstrap.server.luau`, `PlayerData.luau`, GDD 09) | https://create.roblox.com/docs/reference/engine/classes/DataModel#BindToClose | Official docs (checked 2026-12-18) | High | `game:BindToClose(fn(closeReason: Enum.CloseReason))` runs all bound callbacks in parallel on shutdown. The server waits a **hard maximum of `30` seconds** for all callbacks to finish before force-terminating Luau. ProfileStore registers its own `BindToClose` handler (`ProfileStore.IsClosing = true`, ending active sessions and flushing final saves). Use `RunService:IsStudio()` to avoid stalling local Studio stops. |

---

## 4. Player Attributes Replication

| Need | Source (URL) | Type | Trust | Key facts |
|---|---|---|---|---|
| Public `Player` attributes (`LeadHeroId`, `Rebirths`, `IsVip` in `Economy.luau`, GDD 09) | https://create.roblox.com/docs/studio/properties | Official docs (checked 2026-12-18) | High | `Instance:SetAttribute(name, value)` / `GetAttribute(name)` / `GetAttributeChangedSignal(name)`. Attributes set by the **server** on a replicated instance (e.g. `Player` in `Players`) automatically replicate to **all clients**. Attributes set by a `LocalScript` are local-only and never replicate to server or other clients. Delete an attribute by setting `nil`. |
| Supported attribute types & caveats (`Economy.luau`, `Fx.luau`, GDD 09) | https://create.roblox.com/docs/studio/properties | Official docs (checked 2026-12-18) | High | Supported types: `string`, `boolean`, `number`, `UDim`, `UDim2`, `BrickColor`, `Color3`, `Vector2`, `Vector3`, `CFrame`, `NumberSequence`, `ColorSequence`, and `InstanceHandle` (for instance references). Luau tables are **not** supported. Cannot set attributes on top-level services (`Players`, `Workspace`, `ReplicatedStorage`), only on child instances such as `Player`. Connect `GetAttributeChangedSignal` before changes occur; read initial values on join with `GetAttribute`. |

---

## Gaps

- **Exact `ProfileStore` `1.0.3` git tag diff vs `main`:** `wally.toml` on `main` declares `version = "1.0.3"`, and `OnSave`/`OnAfterSave` are documented in `docs/api.md` on `main`. When copying `ProfileStore.luau` into `src/server/Data/`, verify `OnSave` and `OnAfterSave` signals are present in the exact vendored commit (no external gaps found).
- **`DataModel` and `MarketplaceService` engine reference HTML fetch:** Direct HTTP fetches to `create.roblox.com/docs/reference/engine/classes/DataModel` and `MarketplaceService` returned `HTTP 502` during verification; facts were confirmed via search-indexed official Creator Hub pages (`BindToClose` 30 s limit, `Enum.CloseReason`, `ProcessReceipt` enums).
