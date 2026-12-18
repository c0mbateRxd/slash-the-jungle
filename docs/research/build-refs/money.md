# Monetization, Policy, Analytics, Publishing & DevEx Reference

Date checked: `2026-12-18` (all `create.roblox.com` docs checked carry `last_updated: 2026-12-18`).  
Serves: `src/server/Receipts.luau`, `src/server/Data/PlayerData.luau`, `src/server/Summon.luau`, `src/server/Telemetry.luau`, `src/shared/Config/Products.luau`, `src/shared/SummonOdds.luau`, and GDD sections [03](docs/gdd/03-heroes-summons.md), [05](docs/gdd/05-monetization.md), [09](docs/gdd/09-tech-architecture.md), [10](docs/gdd/10-launch-analytics.md).

---

## 1. MarketplaceService: Receipts, Passes, Prompts & Rate Limits

| Need | Source (URL) | Type | Trust | Key facts |
|---|---|---|---|---|
| `ProcessReceipt` contract, receipt fields & enums (`Receipts.luau`, GDD 09) | https://create.roblox.com/docs/reference/engine/classes/MarketplaceService | official (`2026-12-18`) | high | Signature: `MarketplaceService.ProcessReceipt(receiptInfo: Dictionary): ProductPurchaseDecision`. Set once in a single server `Script`. `receiptInfo` keys: `PurchaseId` (unique ID), `PlayerId` (user ID), `ProductId`, `PlaceIdWherePurchased`, `CurrencySpent`, `CurrencyType` (always `Enum.CurrencyType.Robux`), `ProductPurchaseChannel` (`Enum.ProductPurchaseChannel`). Returns `Enum.ProductPurchaseDecision.PurchaseGranted` or `NotProcessedYet`. Never use `PromptProductPurchaseFinished` to grant products. |
| `ProcessReceipt` retries, timeouts & concurrency (`Receipts.luau`, `PlayerData.saveAndWait`, GDD 09) | https://create.roblox.com/docs/reference/engine/classes/MarketplaceService | official (`2026-12-18`) | high | No time-based retry: if `NotProcessedYet` is returned, `ProcessReceipt` only re-fires on that server if the user initiates another developer product purchase or rejoins any server in the experience. No yield timeout (callback can yield while server runs). Unresolved purchases are not refunded after escrow expires. Multiple pending receipts fire in non-deterministic order; a receipt may run on two servers simultaneously if a player hops servers before the first returns; backend recording can fail even after returning `PurchaseGranted`. |
| Developer product listing & cross-game deprecation (`Products.luau`, GDD 05/09) | https://create.roblox.com/docs/production/monetization/developer-products | official (`2026-12-18`) | high | `MarketplaceService:PromptProductPurchase(player: Instance, productId: int64, equipIfPurchased?: boolean, currencyType?: CurrencyType): ()`. Only products belonging to the current experience can be prompted. Starting **May 30, 2026**, cross-game developer product and pass sales are disabled. Roblox continuously audits `ProcessReceipt`; flagged **Listed** products are hidden from external Store surfaces until fixed. |
| Game pass prompting, ownership cache & live grants (`PlayerData.luau`, `Receipts.luau`, GDD 05/09) | https://create.roblox.com/docs/reference/engine/classes/MarketplaceService | official (`2026-12-18`) | high | `MarketplaceService:PromptGamePassPurchase(player: Instance, gamePassId: int64): ()`. `MarketplaceService:UserOwnsGamePassAsync(userId: User, gamePassId: int64): boolean` is cached, updates on `PromptGamePassPurchaseFinished`, and supports **Transparent Batching** (concurrent `task.spawn` calls combine into fewer HTTP requests). `PromptGamePassPurchaseFinished(player: Instance, gamePassId: int64, wasPurchased: boolean)` fires on prompt close; `wasPurchased` is `true` only if OK succeeded. |
| Game pass free trials (`Receipts.luau`, GDD 05) | https://create.roblox.com/docs/production/monetization/game-passes | official (`2026-12-18`) | high | Starting **December 2, 2026**, free trials are available for passes with trials enabled (new passes default to disabled). |
| Purchase rate limits & 60 s in-experience rule (`Products.luau`, `Receipts.luau`) | https://create.roblox.com/docs/marketplace/marketplace-fees-and-commissions | official (`2026-12-18`) | high | The documented **60-second in-experience rule** and purchase caps (**9 successful purchases/min/user**, **1 purchase request per 2 s/item/user**, **max 3 successful purchases/user/item**) apply to **Limiteds** sold in-game or in the Marketplace. General developer product / pass purchase rate limits are **UNVERIFIED**. Creator share on developer products/passes is **70%** (30% Roblox fee). |

---

## 2. Paid Random Items Policy (May 2026) & PolicyService

| Need | Source (URL) | Type | Trust | Key facts |
|---|---|---|---|---|
| May 2026 policy scope & direct/indirect Robux rule (`Summon.luau`, `Products.luau`, GDD 03/05) | https://create.roblox.com/docs/production/monetization/paid-random-items | official (`2026-12-18`) | high | Covers capsule items, enhancement items, combination items, probability modifiers (luck boosts, pity systems, rate-up scrolls), and paid shop refreshes bought directly with Robux or indirectly via Robux-purchased currency (e.g., Crystals, Trait Scrolls). Purely gameplay-earned random rewards (never purchasable directly/indirectly with Robux, e.g., earned Gems) are exempt; rewarding randomized items for video ads is prohibited under Advertising Standards. |
| May 2026 staff/community clarification (`SummonOdds.luau`, GDD 03) | https://devforum.roblox.com/t/clarifying-requirements-for-paid-random-items/4654622 | community (`2026-05-26`) | medium | Thread posted `2026-05-26` (`Clarifying Requirements for Paid Random Items`) discussing the May 2026 enforcement wave; exact staff-post text inside replies was not parsed (**UNVERIFIED** beyond the official docs page). |
| Odds disclosure, rounding, pity & luck-boost rules (`SummonOdds.luau`, GDD 03/05) | https://create.roblox.com/docs/production/monetization/paid-random-items | official (`2026-12-18`) | high | Must disclose all possible outcomes as probability percentages summing to **100%** before purchase. Long decimals: round to **≥ 4 decimal places past the first non-zero digit** and show a disclaimer (e.g., `"Probabilities are rounded; total of displayed individual probabilities may not equal 100%."`). Large pools may use a clickable `"Info"` or `"Details"` button (standalone `(i)` icon is **not** sufficient). Paid luck modifiers must numerically explain their impact and dynamically update displayed odds when active. Pity: if odds stay fixed until threshold, disclose purchases required to trigger; if odds change per purchase, update before each purchase. Zero-benefit outcomes (e.g., skin for unowned item) are prohibited. |
| Restricted-user treatments (`PlayerData.luau`, `Summon.luau`, GDD 03/05) | https://create.roblox.com/docs/production/monetization/paid-random-items | official (`2026-12-18`) | high | When `ArePaidRandomItemsRestricted` is `true`, user cannot interact with paid random generators (direct or indirect). Compliant options: unpaid earnable path, pre-determined non-random order disclosed upfront, direct guaranteed purchase (priced at expected value), hiding/removing the paid random item, blocking with message, or teleporting away. |
| `PolicyService:GetPolicyInfoForPlayerAsync` fields & limits (`PlayerData.luau`, GDD 03/09) | https://create.roblox.com/docs/reference/engine/classes/PolicyService | official (`2026-12-18`) | high | Signature: `PolicyService:GetPolicyInfoForPlayerAsync(player: Instance): Dictionary`. Fields: `ArePaidRandomItemsRestricted` (boolean), `IsContentSharingAllowed` (boolean), `IsPaidItemTradingAllowed` (boolean), `IsPhotoToAvatarAllowed` (boolean), `IsSubjectToChinaPolicies` (boolean), `AllowedExternalLinkReferences` (array, legacy—always empty), `IsEndlessContentLoadAllowed` (boolean). Errors if `> 100` concurrent unresolved HTTP calls are queued. Call in `pcall` and fail closed (`restricted = true`). |

---

## 3. Price Optimization & Dynamic Price Check

| Need | Source (URL) | Type | Trust | Key facts |
|---|---|---|---|---|
| Dynamic pricing & eligibility (`Products.luau`, shop UI, GDD 05) | https://create.roblox.com/docs/production/monetization/price-optimization | official (`2026-12-18`) | high | Requires **≥ 60,000 transactions over the last 30 days** for statistically significant tests. Prices must not be hardcoded in UI; query on the client via `MarketplaceService:GetProductInfoAsync` (or `GetProductInfo`) and read `PriceInRobux` so regional/test cohort prices display accurately. Validate via Creator Hub **Dynamic Price Check**. |
| `InfoType` enum & discount fields (`Products.luau`, shop UI) | https://create.roblox.com/docs/reference/engine/enums/InfoType | official (`2026-12-18`) | high | `Enum.InfoType.Product` (`1`) for developer products; `Enum.InfoType.GamePass` (`2`) for passes (note: `price-optimization.md` contains a typo `GamePasses`; engine enum is `GamePass`). `GetProductInfoAsync` returns `PriceInRobux` (number), `UserBasePriceInRobux` (number), `PriceDiscountDetails` (array with `Type`, `AmountInRobux`, `Percent`), `TargetId` (number). |

---

## 4. Game Icon and Thumbnail Specs

| Need | Source (URL) | Type | Trust | Key facts |
|---|---|---|---|---|
| Experience icon specs (GDD 10) | https://create.roblox.com/docs/production/publishing/experience-icons | official (`2026-12-18`) | high | **1:1 square**, at least **512×512 px**; scales down to **150×150 px** in lists/search. One icon per locale. Must follow Community Standards and represent actual gameplay. |
| Experience thumbnail & video specs (GDD 10) | https://create.roblox.com/docs/production/publishing/thumbnails | official (`2026-12-18`) | high | Up to **10 images or videos** on detail page. Images: **16:9 aspect ratio**, ideally **1920×1080 px**; formats `.jpg`, `.gif`, `.png`, `.tga`, `.bmp` (non-16:9 stretched). Keep essential art/text out of the **bottom** safe zone (player count overlay). Videos: authentic gameplay, **3 uploads/month** quota, not supported on Xbox, PlayStation, or VR. |
| Thumbnail personalization (GDD 10) | https://create.roblox.com/docs/production/publishing/thumbnails | official (`2026-12-18`) | high | Activates with **2 or more** active Home Page thumbnails; images must be **under 3 MB** and **1920×1080 px**. Tested games saw **+8.5% average** (+50% max) qualified play-through rate. Open Cloud API (`/thumbnail-personalization-api/v1/universes/{universeId}/thumbnails/...`) rate limits: `100/min` per API key owner, `1000/min` per IP (`thumbnail-personalization.md`). |

---

## 5. AnalyticsService Limits and Dashboards

| Need | Source (URL) | Type | Trust | Key facts |
|---|---|---|---|---|
| Global rate limit, retention & dashboards (`Telemetry.luau`, GDD 10) | https://create.roblox.com/docs/production/analytics/event-types | official (`2026-12-18`) | high | Server-only in published experiences. Global rate limit: **`120 + (20 * CCU)`** requests/min. Retention: **90 days** from last data received. Four dashboard sets: **Economy**, **Funnel**, **Journey**, **Custom**. Max **3 custom fields** (`Enum.AnalyticsCustomFieldKeys.CustomField01`–`03`) per event; **8,000** combined unique values across all custom fields (excess grouped as `"Other"`). Limits reset daily. |
| `LogOnboardingFunnelStepEvent` (`Telemetry.luau`, GDD 10) | https://create.roblox.com/docs/reference/engine/classes/AnalyticsService | official (`2026-12-18`) | high | Signature: `LogOnboardingFunnelStepEvent(player: Player, step: int, stepName: string, customFields?: Dictionary): ()`. `step` must be **1–100** (skipped steps auto-fill). Max **10 funnels** per experience (`event-types.md`). |
| `LogEconomyEvent` (`Telemetry.luau`, GDD 10) | https://create.roblox.com/docs/reference/engine/classes/AnalyticsService | official (`2026-12-18`) | high | Signature: `LogEconomyEvent(player: Player, flowType: AnalyticsEconomyFlowType, currencyType: string, amount: float, endingBalance: float, transactionType: string, itemSku: string, customFields?: Dictionary): ()`. Limits: **20** `transactionTypes` (excess → `"Other"`), **100** `itemSkus` (excess → `"Other"`). **Note discrepancy:** `AnalyticsService.md` states **5** unique `currencyType` values, while `event-types.md` states **10** resource types. |
| `LogCustomEvent` (`Telemetry.luau`, GDD 10) | https://create.roblox.com/docs/reference/engine/classes/AnalyticsService | official (`2026-12-18`) | high | Signature: `LogCustomEvent(player: Player, eventName: string, value?: double, customFields?: Dictionary): ()`. Max **100** unique `eventNames` per experience. Requires a `Player` instance (server-wide errors cannot use it). |
| `LogProgressionEvent` (`Telemetry.luau`, GDD 10) | https://create.roblox.com/docs/reference/engine/classes/AnalyticsService | official (`2026-12-18`) | high | Signature: `LogProgressionEvent(player: Player, progressionPathName: string, status: AnalyticsProgressionType, level: int, levelName: string, customFields?: Dictionary): ()`. **Does not currently display in any Roblox-provided charts.** |

---

## 6. DevEx Rates

| Need | Source (URL) | Type | Trust | Key facts |
|---|---|---|---|---|
| Standard, legacy & U.S. 18+ DevEx rates (GDD 05) | https://create.roblox.com/docs/production/monetization/developer-exchange | official (`2026-12-18`) | high | Standard rate (Earned Robux acquired on/after **Sept 5, 2025, 10:00 AM PT**): **$0.0038 USD / Robux** (**$114 USD** per 30,000 R$). Legacy rate (pre-Sept 5, 2025 balances, cashed out first): **$0.0035 USD / Robux** (**$105 USD** per 30,000 R$). Higher **U.S. 18+ rate**: **$0.0054 USD / Robux** for eligible experiences on dev products, passes, subscriptions, and private servers bought by ID/age-verified U.S. 18+ users. Minimum cash-out: **30,000 Earned Robux**; requires W-9/W-8 tax form and ~10 business days for first payout. |

---

## Gaps

- **Developer product / game pass purchase rate limits:** The 60-second in-experience rule and 9/min, 1 per 2 s, max 3/item limits are explicitly scoped to **Limiteds** in `marketplace-fees-and-commissions.md`; any per-user purchase throttle for Developer Products or Game Passes is **UNVERIFIED**.
- **May 2026 DevForum staff clarifications:** `https://devforum.roblox.com/t/clarifying-requirements-for-paid-random-items/4654622` was confirmed as a May 26, 2026 thread, but individual staff reply text was not scraped; all policy requirements above come directly from `paid-random-items.md` (`last_updated: 2026-12-18`).
- **Economy currency limit discrepancy:** `AnalyticsService.md` specifies **5** unique `currencyType` values per experience, whereas `event-types.md` lists **10** resource types; treat **5** as the safer ceiling until tested in Creator Hub.
- **USD paid per Robux assumption (`$0.0125/R$` in GDD 05):** Base Robux retail pack pricing was not verified in this pass (**UNVERIFIED**).
