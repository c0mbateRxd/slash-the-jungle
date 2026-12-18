# 06 · UX: HUD, Buttons, Settings and Offers

Part of the [GDD master](00-master.md). Sources: `docs/research/ui-2026-12.md`, `settings-2026-12.md`, `complaints-offers-2026-12.md`, `launch-2026-12.md`. Values tagged **[TUNE]** are starting points for playtests; untagged rules come from Roblox docs or the research.

## Button budget (fixed: 2 custom combat buttons + Jump)

| Input | Phone (landscape) | PC | Gamepad |
|---|---|---|---|
| Move (left/right only) | Roblox thumbstick, bottom-left | A/D or ←/→ | left stick |
| Jump (Slam = Jump again in the air) | Roblox Jump button, bottom-right | Space | A |
| **Skill**: fires the lead hero's Ultimate at 100% charge | 72 px **[TUNE]** circle left of Jump, with a charge ring | E | X |
| **Recall**: one tap while Spore is red (under 30%) returns home for 25% of the bag; greyed out above 30% | 60 px **[TUNE]** above Skill; reads "Recall −25%" | R | B |

All touch targets are at least 44 × 44 px with at least 8 px between them (research: 44 px minimum; the Roblox top bar also moved to 44 px). Bindings go through the Input Action System, so one action serves touch, keys and gamepad ([09](09-tech-architecture.md)). There is no attack button: swinging is automatic while walking into vines.

## Screen layout (phone landscape; info stays in the top 40%)

```
┌───────────────────────────────────────────────────────────────┐
│[Roblox menu]   ███████ SPORE 18s ███████       🪙 12.4B  💎 340 │  top bar: Spore bar centred,
│                 42 m · best 87 m · Bag 3.1M                 [≡] │  currencies top-right, [≡] More
│                                                        [⬆] [✦] │  hub only: Upgrades, Summon,
│                                                        [👥] [🛒]│  Squad, Shop (hidden in the lane)
│                                                               │
│               (lane: player, squad, vines)                    │
│                                                    [Recall]   │
│  ( stick )                                    [Skill] (Jump)  │
└───────────────────────────────────────────────────────────────┘
```

- **In the lane** only the top bar and the three combat buttons show. Menu buttons hide, so nothing can be tapped by mistake mid-run.
- **In the hub** the 4 menu buttons appear on the right edge, and the **Upgrades panel opens by itself** as a side panel after each bank (not while Auto-Delve is on; while it is on, a top-bar chip "Auto: ON" turns it off with one tap anywhere). Any open offer card closes as soon as the player is in the lane (not a pop-up; it collapses with one tap and the Upgrades panel (only it) stops opening by itself for the session once the player collapses it twice, counted in `Hud`). Bank → buy an upgrade = 1 tap.
- **More [≡]** drawer: Settings, Codes, Index (hero collection), Update notes (text from `LiveOps/Schedule` `notes {version, text}`; red dot when `version` is newer than `Settings.notesSeen`; opening the notes sends `UpdateSetting {key = "notesSeen", value = version}`). (Quests are cut from V1; round 4.) APL puts its secondary items in a "More" menu; DevForum creators report cluttered mobile HUDs using 40–50% of the screen.
- Active boosts (potions, Server Luck, Blood Bloom, live events) show as small timer chips under the top-bar currencies. The Index is a grid of hero cards: unowned heroes as silhouettes, owned ones with shiny and star badges.
- `ScreenGui.ScreenInsets = CoreUISafeInsets` on every interactive ScreenGui, so nothing sits under a notch or the Roblox menu.

### Tap counts **[TARGET]**

| Task | Taps |
|---|---|
| Bank, then buy an upgrade | 1 |
| Summon ×1 or ×10 | 2 (Summon → ×1/×10; the panel has Gem ×1 and ×10 and Crystal ×1 and ×10 buttons, the Crystal ones hidden for restricted players) |
| Equip a hero into the squad | 2 (Squad → tap hero; the best hero is auto-suggested) |
| Buy a pass | 2 + Roblox's own confirm |

## Visual style of UI (from the research on 2025–26 simulator UIs)

| Element | Rule |
|---|---|
| Buttons | `UICorner` (scale-based), `UIStroke` 3 px dark outline **[TUNE, research range 2–5 px]**, `UIGradient` lighter top / darker bottom; native drop shadows (new UI capability) instead of 9-slice images |
| Press feedback | a `UIScale` child tweened 1 → 0.9 in 0.1 s (`Quad`, `Out`) on press, back to 1 on release or leave; the button's `AnchorPoint` is (0.5, 0.5) so layouts don't shift; plus the UI tap sound ([07](07-audio.md)) |
| Fonts | **Fredoka One** (`Enum.Font.FredokaOne`) for titles and button labels; **Builder Sans** (`Enum.Font.BuilderSans`) for numbers and small labels (heavy strokes on Luckiest Guy cause overlap artifacts). Minimum 16 px |
| Text sizing | fixed `TextSize` + `AutomaticSize`. No `TextScaled` on damage numbers or any animated text (it rebuilds glyphs at every size and spikes the frame time) |
| Theme | one `StyleSheet` with design tokens (Roblox UI Styling, fully released), so colours and corner sizes change in one place |
| Colours **[TUNE]** | panel `#1E1E2E`, text `#FFFFFF`, muted text `#C8C8D8`; Coins `#FFC83D`, Gems `#3DD8FF`, Crystals `#FF4FD8`; buy button `#15803D`, close × `#B91C1C` (dark enough for white text); rarity frames Rare `#3B82F6`, Epic `#A855F7`, Legendary `#F5B700`, Mythic `#EF4444`, Secret gradient `#FF4D4D → #FFD84D → #4DFF88 → #4DB8FF → #B84DFF` (text on it sits on a `#1E1E2E` label) |
| Colour-blind rule | colour never carries meaning alone: every rarity also has its own frame shape and icon, and the Spore bar's states also change the icon (more than 5% of people have colour-vision deficiency, Roblox accessibility guide) |
| Contrast | every text/background pair passes a contrast ratio of at least 4.5 via `Color3:GetContrastRatio`, checked once in M2 for the token pairs above (and again only if a colour changes) **[TARGET]** |
| Red dots | appear only for something **free to claim** (and unread Update notes) (daily reward, free summon, new hero in the index), never for a sale, so the dot keeps its meaning. PS99 uses red badges `#F71053` |

## Settings (More → Settings; saved in the profile's `Settings`)

Chosen from what the top games offer and what players ask for most (separate volume sliders, a low-graphics mode):

| Setting | Default | Notes |
|---|---|---|
| Music volume / SFX volume (`musicVol`, `sfxVol`) | 0.5 / 0.8 **[TUNE]** | separate sliders, as asked on DevForum; Master volume is Roblox's own |
| Low graphics mode (`lowGfx`; values `"auto"`, true, false; it also hides other players' accessories and layered clothing on this client) | `"auto"` = on if `q ~= Enum.SavedQualitySetting.Automatic and q.Value <= 3` **[TUNE]**, where `q = UserSettings():GetService("UserGameSettings").SavedQualityLevel` (an enum, not a number; Automatic counts as off); or on/off | removes particles, other players' heroes and shadows (PS99 "Potato Mode", Blox Fruits "Fast Mode") |
| Hide other players' heroes (`hideOtherHeroes`) | off | PS99 "Show Other Pets" |
| Damage numbers (`dmgNumbers`) | on | Blox Fruits "Damage Counter" |
| Screen shake and hit-stop (`shake`; values `"auto"`, true, false) | `"auto"` = follows `GuiService.ReducedMotionEnabled`; or on/off | Roblox reduced-motion guidance |
| Skip summon animation below (`skipBelow`) | 3 (rarity ids: 1 Rare, 2 Epic, 3 Legendary, 4 Mythic, 5 Secret; reveals below the value are skipped, so 1 skips none and 3 skips Rare and Epic; Daily Shop rolls follow it too) | Sol's RNG "cutscene skip rarity"; free players can set at most 3 (`skip_below_free_max`), so Legendary, Mythic and Secret always play; the Skip Summon Animation pass skips every reveal whatever `skipBelow` says; the server clamps `skipBelow` to 3 for players without it |
| Show other players' rare pulls (`showAnnounce`) | on | turns off server announcements for that player only |

The Squad panel shows a one-line Dojo summary ("Dojo: 6 heroes · 1.2M an hour") so players can see what the auto-filled Dojo earns. The game also reads `GuiService.PreferredTextSize` (scales text through the StyleSheet: Medium 1 (the default), Large 1.15, Larger 1.3, Largest 1.5) and `GuiService.PreferredTransparency` (multiplies panel background transparency). Language: Roblox automatic translation (AutoLocalize) only in V1.

## Offers without pop-up spam

Roblox's guidance prefers a shop players open themselves over interruptions, and allows timed offers only with true timers. Value-triggered offers convert about 3.2× time-triggered ones (a mobile figure, secondhand, not Roblox data). Our rules:

1. **One screen at join**, and it is never an offer: Dojo earnings (already credited) + the daily login reward (+ VIP Gems) on one card with one "Collect" button (no ×). A pending FTUE Epic reveal plays after it. The card is skipped when there is no Dojo income and no login reward ready, and while `FirstBankDone` is false, so it never covers the FTUE (even after a rejoin); until then `loginReady` is false and `Claim {what = "login"}` is rejected, and the login streak starts with the first card after that (`loginReady` is decided at join only, so the card never appears mid-session). After the card, a saved `PendingKeepLootBag` > 0 opens the Keep Loot screen, and a saved `PendingTrait` opens the trait confirm. Update notes appear as a red dot on More, not a pop-up.
2. **Offers only at decision points**, shown as one card inside a screen that appears anyway:

| Trigger (the screen already open) | Card | Limit |
|---|---|---|
| Out-of-Spore screen, bag > 0 | Keep Loot 29 R$ | every time; it is the screen's own choice |
| Out of Spore 3 times in a row, the deepest and shallowest of the 3 within 10 m (a bank, Recall or Rebirth in between, or the card being added, resets the count) | Deep Lungs pass card, shown right after the Keep Loot screen closes; the streak is counted by the server in `Economy` (from `Lane.onOutOfSpore`), which adds `lungs` to the pending `offers` list only when that third run opens the out-of-Spore screen (bag > 0; otherwise the streak waits for the next such run) and the player does not own Deep Lungs; `LastLungsOfferUtc` is set only when the client reports `ClientEvent {kind = "offer_view", value = "lungs"}` | once a day **[TUNE]** |
| First return to the hub (or join) after the first zone 1 boss kill (`MaxZoneEverCleared` ≥ 1), at least 60 s after join, while `StarterPack.shownUtc` = 0 and not bought (the boss itself shows only a toast in the lane) | Starter Pack 49 R$ with a real 24 h timer; `Economy` adds `starter` to the pending `offers` list (on hub return, or from a timer 60 s after join if the boss was already killed and the player is in the hub; if not, it waits for the next hub return) and the client opens the card by itself; `StarterPack.shownUtc` is set when the client reports `offer_view` = starter | once per account |
| Upgrades panel when no card is affordable after 3 banks in a row, and 2× Amber not owned | 2× Amber pass card at the bottom of the panel | once per session **[TUNE]** |
| Summon screen (its header shows the Crystal balance) | Crystal packs in a strip under the summon buttons (hidden for restricted players) | always there; it is the shop |

3. Offers that are saved (Starter Pack, Deep Lungs) are decided by the server as above. On a hub return the order is: Keep Loot screen (or, on a return without one, the Starter Pack card), then the auto-opening Upgrades panel, each waiting for the one before to close. The rest ("3 banks in a row", "Upgrades panel collapsed twice") is kept for the session only, in the client's `Hud` module, and passed to the pure `OfferRules.canShow(trigger, ctx)` with `ctx = {inLane, cardOpen, banksNoAfford, coins2xShown, ownedPasses}`; it decides only the 2× Amber card and the client-side gates (never in the lane, never over another card). The Starter Pack and Deep Lungs limits are kept by the server in `Economy`, which keeps a list of pending offers and sends it as `offers` in `State`; the client shows them one at a time when no card is open (Keep Loot first) and reports each with `offer_view` (Keep Loot is never in the list: it comes from `PendingKeepLootBag`, and its `offer_view` only starts the `offer_buy` window), which removes it from the list; entering the lane clears the list. the Starter Pack and the once-a-day Deep Lungs card are saved (`StarterPack`, `LastLungsOfferUtc`).
4. **Never during a delve, never covering the combat buttons, never more than one product card on screen at a time.** Every card closes with one tap on a 44 px ×; closing the Keep Loot screen with × is the same as declining (`KeepLoot {choice = "decline"}`); × and Decline are disabled while the Robux prompt is open.
5. **Shop** is a destination: passes, Crystals, potions, Server Luck, Trait Scrolls; the Starter Pack as a banner with its countdown while `StarterPack.shownUtc` > 0, not bought and under 24 h old; season pass from update 3. The daily shop (08) is a "Daily" tab inside Shop, shown while `daily_shop` is enabled (no red dot: it costs Gems).
6. **Timers are real** (no reset countdowns), as Roblox policy requires. Roblox's 60 s in-experience purchase rule covers Limiteds only (create.roblox.com/docs/marketplace/marketplace-fees-and-commissions, checked 18 Dec 2026); developer products and passes can be bought at once, so no Robux button waits.

## FTUE (first 3 minutes), screen by screen

| Step | Time | What happens | What is shown |
|---|---|---|---|
| 1 | 0 s | spawn facing the lane | one arrow "→ Hold to cut" on the stick side |
| 2 | < 3 s | first vine cut, coin pop and blip | coin counter appears |
| 3 | ~0:12 (yellow at 50% Spore comes about 12 s into the first delve) | first Spore warning (yellow, 50%) | Spore bar pulses; one-line hint "Walk back to bank!" |
| 4 | ~20 s, in the lane | first upgrade affordable | a small arrow at the screen edge points back to the hub (menus are hidden in the lane) |
| 5 | first bank | +50 Gems; Upgrades panel opens by itself; Summon, Squad and Shop buttons appear (hidden until `FirstBankDone`) | the arrow points at the affordable card |
| 6 | first upgrade bought (sim median 24 s; server-set) | the arrow fades | none |
| 7 | 45 s | Ryo Thunderstep joins the squad as lead (scripted); the Summon button gets its red dot now, so the first real summon follows the Epic | a top-bar toast; the full reveal plays at once in the hub, or at the next hub return |
| 8 | < 3:00 | first real summon done (the second hero; the Epic at 45 s is a grant). Server-set steps also only move forward. FTUE out-of-Spore runs do not count toward the Deep Lungs streak. (any summon or free summon after the first bank while `FtueStep` < 8; server-set) | the new hero joins an empty squad slot by itself (any new hero does while a slot is free) |

Each step is an `ftue_step` event ([10](10-launch-analytics.md)).

Three one-time hints follow the FTUE (saved as `Hints {jump, skill, boss}` booleans): the first thorn warning shows a pooled red ground marker, an arrow and "JUMP"; the first full Skill charge makes the Skill button glow with "Tap!"; the first boss flashes its weak point with "Jump, then Jump again to Slam". Keep Loot and the Starter Pack never show on the same return to the hub: Keep Loot wins and the Starter card waits for the next return. Lane-only UI hides as soon as the local x is above 0, except during a teleport grace; hub panels open only on the server's `State`.
