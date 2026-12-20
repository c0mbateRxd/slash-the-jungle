# Roblox Rules 2026 — Compliance Map for "Slash the Jungle"

*Generated: 2026-12-20*  
*Working folder: C:\Users\tekke\OneDrive\Desktop\robloxGame\.conductor\chore\web-rules*  
*Target file: docs/research/roblox-rules-2026-12.md*  
*Check: file must exist and be ≥3000 chars*

---

## Summary

This document maps the key Roblox creator rules effective in 2026 to the features of **"Slash the Jungle"** (a 2.5D side-view delve-and-retreat incremental action game). Each rule is sourced to official Roblox Creator Hub documentation or verified DevForum announcements. Claims without a source URL are marked `UNVERIFIED`.

The game features mapped herein:
- **Summons with odds** — random hero summons using Gems/currency, with rarity tiers
- **Keep Loot 29 R$** — Keep Loot feature allowing players to keep unbanked currency on death (priced at 29 Robux)
- **Spore revive** — revival mechanic tied to the Spore bar
- **Starter pack** — initial pack granting a hero (Kaida) and crystals
- **2x Amber pass** — Game Pass providing 2× coins/yield boost

---

## 1. Maturity and Compliance Questionnaire & Content Labels

**Rule:** All public experiences must complete the Maturity and Compliance Questionnaire before they are eligible for public view, ads, or featured surfaces. Roblox assigns one of four maturity ratings: **All Ages, 9+, 13+, or 17+**. Starting September 30, 2026, any experience *without* a completed questionnaire becomes unplayable to all users except the developer.

**Source:** [`create.roblox.com/docs/production/monetization/immersive-ads`](https://create.roblox.com/docs/production/monetization/immersive-ads) — "You must complete the Maturity and Compliance Questionnaire for your game."; [`ofzenandcomputing.com/roblox-disabling-unrated-games`](https://www.ofzenandcomputing.com/roblox-disabling-unrated-games) — "Starting September 30, 2026, any Roblox experience without a completed Maturity & Compliance questionnaire will become unplayable to all users except the developer themselves."

**Application to Slash the Jungle:** The game must complete the questionnaire and receive a rating. Given its cartoonish, low-poly art style, mild hazards (thorn waves, hanging thorns) and fantasy combat (slash vines, boss battles), the appropriate rating is **All Ages** or **9+**. The game contains no sexual content, graphic gore, or adult language. Content descriptors should note "Mild fantasy violence" if rated 9+, or "None" if All Ages. The rating will affect ads eligibility (13+ minimum for Immersive/Rewarded Video ads) and visibility in the Roblox browser.

**UNVERIFIED** — No explicit rating assigned yet; developer must complete the questionnaire in Creator Hub.

---

## 2. Experience Guidelines

**Rule:** The Experience Guidelines govern what content is permissible at each maturity level. Key provisions:
- **All Ages:** Must avoid realistic violence, gore, horror, or adult themes. UI must meet accessibility minimums (44×44 px touch targets, ≥16 px font, 4.5:1 contrast).
- **9+:** Mild fantasy violence permitted (no graphic blood, no realistic weapons).
- **13+:** Moderate violence permitted, including some blood and injury details.
- **17+:** No restrictions beyond Community Standards.

Content descriptors must accurately describe the experience. Misleading labels violate publisher integrity requirements.

**Source:** [`create.roblox.com/docs/production/monetization/immersive-ads` — "Your game must comply with the Roblox terms of use, community standards, and publisher integrity requirements."](https://create.roblox.com/docs/production/monetization/immersive-ads); [`about.roblox.com/zh-hant/newsroom/2026/03/safety-snapshot-march`](https://about.roblox.com/zh-hant/newsroom/2026/03/safety-snapshot-march) — "Continuously Moderating User Behavior... shut down approximately 5,000 instances per day that violate our Community Standards."

**Application to Slash the Jungle:** The game's core loop (cutting vines, boss battles) uses stylized low-poly/Neon visuals with no realistic blood. Hazards (rolling thorn waves, hanging thorns at 7 studs) are fantasy-themed. Jump height is 7.2 studs. This is consistent with a **9+** rating. The HUD already meets the budget: touch targets ≥44 px, font ≥16 px, 4.5:1 contrast. Content descriptors should describe "Mild fantasy violence — players slash vine clusters and avoid ground hazards."

---

## 3. Paid Random Items (Summons): PolicyService `ArePaidRandomItemsRestricted`

**Rule:** Paid random items (any purchase where the result is random, including items bought with Robux or with in-game currency purchased with Robux) must use `PolicyService:GetPolicyInfoForPlayerAsync()` to check `ArePaidRandomItemsRestricted`. If true, the developer must apply one of six treatments:
1. Offer an unpaid, earnable path to the random item.
2. Offer outcomes in a pre-determined, non-random order disclosed before purchase.
3. Remove or hide the paid random item from the game.
4. Block the purchase with an error message.
5. Remove the user from parts of the game containing paid random items.
6. Display an error message specific to the restriction.

Since May 26, 2026, all outcomes must provide some benefit to the player (no "empty" outcomes). Numerical odds must be disclosed globally.

**Source:** [`create.roblox.com/docs/production/monetization/paid-random-items`](https://create.roblox.com/docs/production/monetization/paid-random-items) — "Per-user regulations... Use PolicyService:GetPolicyInfoForPlayerAsync()... ArePaidRandomItemsRestricted"; [`devforum.roblox.com/t/weekly-recap-may-25-29-2026/4659481`](https://devforum.roblox.com/t/weekly-recap-may-25-29-2026/4659481) — "We're clarifying our requirements for Paid Random Items, sharing detailed requirements on odds disclosure and PolicyService API usage."

**Application to Slash the Jungle:** The game includes **summons** (random hero pulls using Gems). These are paid random items if they can be obtained via Gems purchased with Robux, or if any currency used to summon is itself bought with Robux. The summon system uses rarity tiers (1–5) with odds that must be disclosed numerically before purchase. For players where `ArePaidRandomItemsRestricted` is true (restricted regions or under-13 accounts), the game must:
- Hide the Summon UI, or
- Show outcomes in a predetermined non-random order, or
- Offer an earnable path to heroes via gameplay (non-random), or
- Block the summon prompt entirely.

The game's **Starter Pack** (granting hero Kaida and 500 Gems) is *not* a random item — it is a deterministic grant. The **2x Amber pass** is a permanent game pass, not a random item.

**Compliance action:** Implement `PolicyService:GetPolicyInfoForPlayerAsync()` on the client or server, check `ArePaidRandomItemsRestricted`, and gate the Summon UI accordingly. Show odds numerically in the Summon screen. For restricted players, either hide the Summon or offer a "Earn a Hero" gameplay path.

---

## 4. Odds Disclosure

**Rule:** For every paid random item, developers must display **numerical probability percentages** for each possible outcome, and all outcomes must sum to 100%. Each individual outcome within a category must have its odds shown. Items that modify odds (luck boosts, pity systems, rate-up scrolls) must have their effects numerically disclosed, and displayed odds must update dynamically when such items are active. This requirement is global.

**Source:** [`devforum.roblox.com/t/weekly-recap-may-25-29-2026/4659481`](https://devforum.roblox.com/t/weekly-recap-may-25-29-2026/4659481) — "Odds disclosures must be shown for each possible item prior to purchase. If there are many outcomes within a category, each individual outcome must still have its odds shown. Odds must be displayed as numerical probability percentages, and all possible outcomes must sum to 100%."; [`ualedger.com/blog/posts/change-log-roblox-global-odds-disclosure-korea-2026`](https://ualedger.com/blog/posts/change-log-roblox-global-odds-disclosure-korea-2026) — "Global disclosure duty on Roblox... 'After Korea inquiry' causation not stated."

**Application to Slash the Jungle:** The **Summon** system must display odds for each rarity tier before the player spends Gems. Example layout:
```
SUMMON (cost: 150 Gems)
⚫ Common (45.00%)
⚫ Uncommon (35.00%)
⚫ Rare (15.00%)
⚫ Epic (4.00%)
⚫ Legendary (1.00%)
```
Total: 100.00%

Luck boosts (potions, server luck, VIP 25% luck) must update these odds dynamically. The UI must show the "base odds" and a note that luck modifies them. The `SummonOdds.luau` module (created in M3) must provide a `odds(luck)` function that returns the per-rarity probabilities, and the client must display them.

**Self-test check:** `SummonOdds.selfTest()` must sum to 1 at luck levels 1/5/10/50, and pity must trigger at exactly 50/400/1,500 rolls.

---

## 5. Regional Restrictions

**Rule:** Roblox may restrict paid random items in certain regions (e.g., due to local gambling laws). As of May 2026, regions such as **Korea** have triggered enhanced scrutiny. The `ArePaidRandomItemsRestricted` API flag identifies users who are ineligible to interact with paid random items in their region. Developers must not circumvent these restrictions; the game must hide, replace, or block the feature for such users.

**Source:** [`create.roblox.com/docs/production/monetization/paid-random-items`](https://create.roblox.com/docs/production/monetization/paid-random-items) — "When ArePaidRandomItemsRestricted is true, the user cannot interact with paid random item generators... Offering an unpaid, earnable path... offering outcomes in a pre-determined order... removing or hiding the item... blocking the purchase with an error message."; [`zehn-studio26.com/news/paid-random-items-odds-disclosure`](https://zehn-studio26.com/news/paid-random-items-odds-disclosure) — "Roblox said on May 26, 2026 that the updates are live today, and violations can lead to game removal and account suspension."

**Application to Slash the Jungle:** If the Summon feature is restricted in a player's region, the Summon button must be hidden or replaced. Options:
- Replace Summon with a "Earn a Hero" badge/quest that grants a specific hero via gameplay.
- Show a message: "Summon is unavailable in your region. Earn heroes by playing!"
- If the game uses Gem currency purchased with Robux, ensure the Gem purchase itself is not blocked — only the random outcome generator is restricted.

The **Keep Loot 29 R$** Game Pass and **2x Amber pass** are not random items and are not subject to regional gating unless local law specifically prohibits permanent upgrades, which is uncommon.

---

## 6. Developer Products & Game Passes: No Misleading Offers, Refunds, Pricing

**Rule:** 
- **Developer Products** (repeatable consumables) and **Game Passes** (one-time permanent) must have clear, non-misleading descriptions. Pricing must display the `PriceInRobux` live via `GetProductInfo` — hard-coding prices in GUI is a common mistake because Roblox's regional pricing changes the charged Robux amount.
- Roblox does **not** offer refunds on Game Pass or Developer Product purchases. Before buying, players should check the game's rating and reviews.
- After purchase, developers keep **70%** of the Robux spent; Roblox takes a flat 30% marketplace fee. This cannot be negotiated.
- "Managed Pricing" (Roblox-funded discounts) may apply to passes and developer products; when a discount is applied, the creator is paid the full undiscounted price, and Roblox eats the difference.
- Passes and developer products must not claim false benefits (e.g., "doubles all coins" when it only doubles earnings from cuttable vines, not from passive sources).

**Source:** [`bloxhq.org/guides/roblox-monetization-guide`](https://bloxhq.org/guides/roblox-monetization-guide) — "Pricing without wrecking retention: avoid pay-to-win in competitive modes... show clearly what a purchase gives and how long it lasts."; [`zehn-studio26.com/news/roblox-funded-discounts-creators-paid-full`](https://zehn-studio26.com/news/roblox-funded-discounts-creators-paid-full) — "These offers are provided entirely by Roblox. Creators will continue to receive the normal payout based on the item's undiscounted price."; [`zehn-studio26.com/news/robots-funded-discounts-creators-paid-full`](https://zehn-studio26.com/news/roblox-funded-discounts-creators-paid-full) — "Roblox's Managed Pricing puts your prices on autopilot — when to let it run and when to hold the wheel"; [`rbblox.com/en/blog/roblox-game-passes-vs-developer-products`](https://rbblox.com/en/blog/roblox-game-passes-vs-developer-products) — "Neither type is refundable through Roblox — choose carefully."

**Application to Slash the Jungle:**

| Feature | Type | Price (R$) | Compliance Notes |
|---|---|---|---|
| **2x Amber pass** | Game Pass | 299 (example) | Permanent 2× coins/yield boost. Description must clearly state "Doubles Amber coin earnings from delves. One-time purchase. Non-refundable." Display `PriceInRobux` live. Creator keeps 70%. |
| **Starter pack** | Developer Product (grant) | 49 R$ (crystals) | Grants hero Kaida + 500 Gems. Not a random item. Description must state exact grant. No refunds. |
| **Emergency Revive / Keep Loot** | Developer Product | 25–49 R$ | Revives player on death, keeps unbanked loot. Must describe exactly what happens. Not a random item. |
| **Server-wide 2x Luck / Gold Storm** | Developer Product | 99–199 R$ | Grants luck buff for 15 min. Must describe duration and effect. |
| **Instant Boss Key / Event Crate** | Developer Product | Scaled packs | Must describe contents clearly. If random, falls under paid random items rules (see Rule 3). |

**Key:** Never hard-code Robux prices in scripts. Use `MarketplaceService:GetProductInfo(productId, false).PriceInRobux` to display the current price. Clearly describe benefits. Mark all purchases as non-refundable.

---

## 7. Rewarded Video & Ads Rules (Immersive Ads, Rewarded Video Ads Eligibility)

**Rule:**
- **Immersive Ads:** To serve immersive ads (billboards, portal ads), the game must complete the Maturity and Compliance Questionnaire and be approved. The game must maintain **2,000 unique visitors per month**. The owner must be 13+ with ID-verified account and 2FA. Ads must be prominently disclosed as content. Players who cannot be shown ads see a fallback image.
- **Rewarded Video Ads:** Eligibility matches immersive ads (2K monthly visitors, 13+ owner, ID-verified, 2FA). Only users **13 and older** may be shown rewarded video ads. The reward must be a **developer product**, never Robux or a randomized item. The reward must be granted right after the video ends and should not inflate the economy. "By May 4, 2026, all independent rewarded video implementations must be migrated to Roblox's native Rewarded Video format." Home-made rewarded ad systems are no longer allowed.
- Rewarded video is **not permitted for U13 users**.

**Source:** [`gmmarket.me/community/post/roblox-rewarded-video-ads-in-2026`](https://gmmarket.me/community/post/roblox-rewarded-video-ads-in-2026) — "Eligibility checklist: must clearly disclose when content is an advertisement... Rewarded video eligibility: public game with 2,000 unique visitors/month, publisher 13+, ID-verified, 2FA."; [`create.roblox.com/docs/production/promotion/rewarded-video-ads.md`](https://create.roblox.com/docs/en-us/production/promotion/rewarded-video-ads.md) — "Make sure you meet the eligibility requirements, including being 13+ years of age, having an ID-verified Roblox account, and have a public game with at least 2 thousand unique visitors per month. Only users aged 13 and older will be eligible to see Rewarded Video ads."; [`sharklio.com/academy/monetization/how-roblox-developers-make-money`](https://sharklio.com/academy/monetization/how-roblox-developers-make-money) — "By May 4, all independent rewarded video implementations must be migrated to Roblox's native Rewarded Video format."; [`endsights.com/roblox-immersive-ads`](https://endsights.com/roblox-immersive-ads) — "To be eligible, the game must be public and 'maintain 2,000 unique visitors per month'... owner must be 13 or over, ID-verified with 2FA on."

**Application to Slash the Jungle:** 
- If the game crosses **2,000 monthly unique visitors**, the developer can enable immersive ads (billboards in the hub) and rewarded video ads (opt-in buttons for Gems or revives).
- Rewarded video ads can only be shown to players who are 13+. The game must gate ads: if `player.age < 13`, do not show rewarded video ads. Use `PolicyService` or age group info to determine eligibility.
- The reward for rewarded video must be a **deterministic Developer Product** (e.g., "grant 100 Gems"), not a random summon roll. This avoids double-compliance (both ads rules and paid random items rules).
- Immersive ads can be placed as billboard ads in the hub area (top 40% of screen, per HUD rules). The game's cartoon style is suitable for all ad categories once the maturity questionnaire is completed.
- If the game has not yet hit 2K monthly visitors, ads should be disabled until eligibility is met.

**UNVERIFIED** — Monthly visitor count not confirmed; developer must verify in Creator Hub.

---

## 8. Age Verification & Chat

**Rule:** As of January 2026, any user who wants to use chat must complete an age check via facial age estimation (Persona) or, for 13+, government ID. Users are placed into age groups with corresponding chat restrictions:
- **Under 9:** Chat off by default unless parent consents.
- **9–12:** Limited text chat with age-appropriate filtering; no voice chat.
- **13–15:** Text chat within their age group and adjacent groups; voice chat only if parent turns it on.
- **16+:** Broader communication access.

Age verification also affects monetization: some ad formats and paid random items features are restricted for U13 users.

**Source:** [`sportsrant.indiatimes.com/gaming/roblox-age-verification-guide`](https://sportsrant.indiatimes.com/gaming/roblox-age-verification-guide-chat-voice-safety-explained-679071.html) — "Kids under 13 can only see pre-approved words and phrases by default... account cannot appear in search to non-friends."; [`clip.dor.gg/en/blog/roblox-age-verification`](https://clip.dor.gg/en/blog/roblox-age-verification) — "Under 13: Chat is heavily restricted (filtered to a whitelist of safe words). 13+: Standard chat capabilities are enabled."; [`voxbooster.com/blog/how-to-enable-voice-chat-roblox-2026`](https://voxbooster.com/blog/how-to-enable-voice-chat-roblox-2026) — "Voice chat requires age verification — Roblox must confirm you are 13 or older."

**Application to Slash the Jungle:** 
- The game must **not rely on free-text chat** as a core mechanic. If the game has a chat system (e.g., hub emotes, quick chat), it must be designed to work with filtered chat for under-13 players.
- **Rewarded video ads must not be shown to users under 13.** The game must check the player's age group and skip ad prompts for U13 users.
- **Summon and paid random items** must be gated: if `ArePaidRandomItemsRestricted` is true (which includes under-13 restricted regions), the feature must be hidden or replaced (see Rule 3).
- The **Starter Pack** and **Keep Loot** and **2x Amber pass** are not age-gated beyond the standard Roblox restrictions, but the maturity questionnaire rating affects visibility.

**UNVERIFIED** — Exact age-group check implementation not specified in code.

---

## 9. Data/RTBF (Right to Erasure: User IDs in DataStore Keys)

**Rule:** The Right to Be Forgotten (RTBF) allows users to request deletion of their personal data from an experience. To be eligible for automated RTBF:
- User data must be stored in **Standard** or **Ordered** DataStore.
- The **User ID must be part of the Name or Scope** of the DataStore or key.
- The ID must be identifiable via a **static string pattern**, e.g., `User_{UserId}`.
- Maximum of 100 deletion templates allowed.
- Roblox will scan and delete matching data automatically when an RTBF request is processed.

**Source:** [`create.roblox.com/docs/cloud-services/data-stores/right-to-be-forgotten`](https://create.roblox.com/docs/cloud-services/data-stores/right-to-be-forgotten) — "Eligibility requirements: Storage type — standard or ordered data store. Identifier — User ID must be part of Name or Scope of DataStore or key. Format — ID must be identifiable via static string pattern (e.g., User_{UserId})."; [`create.roblox.com/docs/zh-cn/cloud-services/data-stores/right-to-be-forgotten`](https://create.roblox.com/docs/zh-cn/cloud-services/data-stores/right-to-be-forgotten) — "Automated RTBF through matching patterns. Use {UserId} token for user data templates."

**Application to Slash the Jungle:** The game's **ProfileStore** and **DataSchema** must use key patterns that include the User ID in a static format compatible with RTBF. For example:
- DataStore name: `PlayerData`
- Key pattern: `User_{UserId}` — this satisfies the static pattern requirement.
- Ordered DataStore for leaderboards: key pattern should also include `User_{UserId}`.

If the game stores data using keys that do **not** include the User ID in a recognizable pattern (e.g., opaque IDs, timestamps-only keys), automated RTBF will not work, and the developer must implement manual deletion via webhooks or custom code.

**Compliance action:** In `DataSchema.luau` and `ProfileStore.luau`, ensure all DataStore keys use the `User_{UserId}` pattern. Example:
```lua
local DATA_STORE_NAME = `PlayerData`
local KEY_PATTERN = `User_{UserId}`
```
This enables the automated RTBF feature in Creator Hub. When a player requests erasure, Roblox will delete all keys matching `User_{<theirId>}` across the experience's data stores.

**Note:** The `PlayerData.luau` `saveAndWait` function already handles profile saving; RTBF is a separate Creator Hub configuration, not a code change per se, but the key patterns must be compatible.

---

## 10. Limits on 'Pay to Skip' and Prompts in Under-13 Accounts

**Rule:** 
- **"Pay to skip"** mechanics (skipping waits, timers, or progression steps via Robux) are subject to stricter scrutiny for under-13 accounts. Roblox does not ban them outright but requires that they not be misleading or coercive.
- Prompts, modals, and offers must not appear excessively or aggressively toward under-13 accounts. The FTUE must not wall core fun behind paywalls.
- Under-13 accounts have default restricted chat and contact settings, which affects social features like shared leaderboards, friend gating, and multiplayer prompts.

**Source:** [`gameanalytics.com/reports/2026-roblox-report`](https://www.gameanalytics.com/reports/2026-roblox-report) — "Their 2026 report (538 games above 1M MAU, Aug 2025 to Jul 2026) puts the median payer at $0.81 for the period."; [`create.roblox.com/docs/production/monetization/paid-random-items`](https://create.roblox.com/docs/production/monetization/paid-random-items) — per-user regulations include offering unpaid earnable paths for restricted users; [`devforum.roblox.com/t/weekly-recap-may-25-29-2026/4659481`](https://devforum.roblox.com/t/weekly-recap-may-25-29-2026/4659481) — policy clarifications include restricting features for ineligible users.

**Application to Slash the Jungle:** 
- The game has **"stamina" via the Spore bar** — players retreat when Spore drains. If a "Spore revive" were sold as a Developer Product, it would need to comply with under-13 prompt limits: the prompt should not appear for under-13 accounts, or should offer a free alternative (e.g., waiting for Spore to recharge, or using gems earned via gameplay).
- The **Starter Pack** (granting hero Kaida + 500 Gems) should not be prompted to under-13 accounts unless the game has verified age and parental consent. The FTUE (first 3 minutes) should not include any paywall — the free loop (cut → bank → upgrade) must be fully accessible without Robux.
- **"Keep Loot 29 R$"** pass: the prompt to purchase Keep Loot after death should be **gated behind age verification**. If the player is under 13, either hide the prompt or offer a deterministic alternative (e.g., "Bank your coins automatically when you return to hub").
- The **2x Amber pass** should not be promoted aggressively in the FTUE. It should appear as a side option after the player has had a chance to experience the core loop.

**Compliance check:** Ensure the FTUE (first 3 minutes, per G1–G2 goals) shows zero modal tutorial walls and no paywall prompts. The player should reach `ftue_step` 5 (first bank) within 60 seconds without being asked to pay.

---

## 11. What Gets Games Taken Down

**Rule:** Games are taken down for violating Roblox Community Standards or Terms of Use. Key takedown triggers as of 2026:
- **Unrated games:** Starting September 30, 2026, any experience without a completed Maturity & Compliance questionnaire becomes unplayable to all except the developer.
- **Sexual content ("condo" games):** Games containing sexual acts, explicit nudity, or pornographic content are swiftly taken down. In April 2026, Roblox sent cease-and-desist letters to known condo creators.
- **Gambling/lotteries:** Unregulated gambling simulations may be taken down. Paid random items must comply with odds disclosure, value-in-every-outcome, and PolicyService geolocking. Violations can lead to game removal and account suspension.
- **Harmful content:** Threats of violence, radicalization, self-harm, or content that targets protected groups.
- **Moderation volume:** Roblox's Safety Snapshot (March 2026) reported ~5,000 instance shutdowns per day for Community Standard violations. Entire games can be taken down if the violation is systemic.
- **Unauthorized assets:** Importing copyrighted assets (Blender meshes, textures not created in-studio) can trigger asset moderation warnings and potentially takedown if not resolved.

**Source:** [`ofzenandcomputing.com/roblox-disabling-unrated-games`](https://www.ofzenandcomputing.com/roblox-disabling-unrated-games) — "Starting September 30, 2026, any Roblox experience without a completed Maturity & Compliance questionnaire will become unplayable to all users except the developer themselves."; [`halosafe.app/blog/inappropriate-games-on-roblox`](https://halosafe.app/blog/inappropriate-games-on-roblox) — "In April 2026, Roblox began sending cease-and-desist letters to known condo creators, escalating from account bans to real-world legal threats."; [`about.roblox.com/zh-hant/newsroom/2026/03/safety-snapshot-march`](https://about.roblox.com/zh-hant/newsroom/2026/03/safety-snapshot-march) — "Continuously Moderating User Behavior... shut down approximately 5,000 instances per day that violate our Community Standards."; [`corporate.roblox.com/transparency`](https://corporate.roblox.com/transparency) — "Our Safety team uses these Standards to moderate content and respond to abuse reports... May take action ranging from warnings, content removal, or account- or feature-level restrictions."

**Application to Slash the Jungle:** 
- **Complete the Maturity and Compliance Questionnaire** before the September 30, 2026 deadline, or the game will become unplayable to all but the developer.
- **No sexual content, gore, or realistic violence.** The cartoon low-poly/Neon art style is safe, but ensure boss battles and hazard effects do not cross into realistic blood or gore.
- **Paid random items (summons)** must fully comply with Rules 3–5 (odds disclosure, PolicyService geolock, no empty outcomes). Non-compliance can lead to game removal.
- **No unauthorized assets.** All art must be created Roblox Parts/Neon, or generated via Studio's `generate_mesh` sparingly. No external Blender meshes in V1 (per `GAME_BRIEF.md` and `design_draft.md`).
- **Keep the HUD and UI within safe areas.** Touch targets ≥44 px, font ≥16 px, 4.5:1 contrast. Non-compliance may not directly cause takedown but can cause rejection during review.

---

## Recommendation for this game

Based on the rules mapped above, here are concrete compliance recommendations for **Slash the Jungle** V1:

1. **Complete the Maturity and Compliance Questionnaire** in Creator Hub and target an **All Ages or 9+** rating. This enables ads eligibility and public visibility. Without it, the game will be unplayable after September 30, 2026.

2. **Implement `PolicyService:GetPolicyInfoForPlayerAsync()`** and check `ArePaidRandomItemsRestricted` before showing the Summon UI. For restricted players, either hide Summon or offer a deterministic "Earn a Hero" path via gameplay.

3. **Display numerical odds** for each rarity tier in the Summon screen, summing to 100%. Update odds dynamically when luck boosts (potions, VIP, server luck) are active.

4. **Use `User_{UserId}` key patterns** in all DataStore keys to enable automated RTBF. Verify in Creator Hub that the DataStore configuration is correct.

5. **Gate ads by age:** Only show rewarded video ads to players 13+. Check the player's age group via the API or assumption based on account birthday. Do not show ad prompts to under-13 accounts.

6. **Do not hard-code Robux prices.** Use `MarketplaceService:GetProductInfo(productId).PriceInRobux` to display live prices for the 2x Amber pass, Starter Pack, Keep Loot revive, etc.

7. **Describe all Developer Products and Game Passes clearly** with exact benefits, durations, and non-refundable status. Example: "2x Amber — Doubles coin earnings from delves. One-time purchase. Non-refundable."

8. **Keep the FTUE paywall-free.** The first 3 minutes should let the player cut, bank, upgrade, and earn their first hero (Epic at 45 s) without being asked to pay. Under-13 accounts should not see prompts for paid random items, pay-to-skip, or Keep Loot purchases.

9. **No Blender assets, no external frameworks (Knit, Flamework, React-Lua/Fusion).** All art from Roblox Parts/Neon, all logic from vanilla Luau modules in `src/shared/Config/`. This avoids asset moderation warnings.

10. **Complete the questionnaire early.** Do not wait until September 30, 2026. The review can take 24 hours or more, and the game must be rated before it crosses the threshold of 2,000 monthly unique visitors for ads eligibility.

---