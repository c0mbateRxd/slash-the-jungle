# Roblox Settings, Accessibility, and Simulator UI Research (2026-12-18)

## 1. Settings menus in top Roblox games

**Pet Simulator 99** includes Music and SFX toggles/volume controls, Show Other Pets (hides other players' pets to cut lag), Potato Mode (strips heavy visual details for low-end devices), Notifications toggles, Trade request controls, and mobile/gamepad vibration alerts. Language settings in-menu: UNVERIFIED. Sources: [ginx.tv](https://www.ginx.tv/en/pet-sim-99-keybinds), [pet-simulator.fandom.com](https://pet-simulator.fandom.com/wiki/Pet_Simulator_Wiki).

**Blox Fruits** provides Background Music, Fast Mode (replaces textures with smooth plastic and removes smoke/darkness), Ally VFX (hides allied attack effects), Damage Counter, Camera Shake, and a Codes tab. Separate SFX sliders, trade toggles, and language options: UNVERIFIED. Source: [blox-fruits.fandom.com](https://blox-fruits.fandom.com/wiki/Settings).

**Sol's RNG** splits audio into Background Music, My Aura BGM, Others' Aura BGM, and SFX channels (UI clicks, server messages). Its Rolling tab offers Auto Skip, an individual Aura Filter (Skip/Keep), and Cutscene Skip Rarity thresholds. Screen shake, damage numbers, and language toggles: UNVERIFIED. Sources: [sol-rng.fandom.com](https://sol-rng.fandom.com/f/t/Settings), [allthings.how](https://allthings.how/sol-s-rng-how-to-change-settings-and-redeem-codes-in-roblox/).

**Anime Vanguards** includes Music sliders/playlists, SFX sliders, Screen Shake toggles, cutscene skipping, Unit Skins visibility, Display Options (player list coloring), Keybinds, and automation filters (Auto Play, Auto-Sell, Auto-Lock, Auto-Fuse). Damage number toggles and trade/language settings: UNVERIFIED. Source: [wiki.vanguards.gg](https://wiki.vanguards.gg/Settings).

**Bee Swarm Simulator** uses a System page (cog icon) with graphics/performance toggles including Hide Other Bees, audio/Music controls, code redemption, and Sticker Market trade request/notification controls. Exact slider names, damage/pollen text toggle, and language options: UNVERIFIED. Source: [bee-swarm-simulator-fanon.fandom.com](https://bee-swarm-simulator-fanon.fandom.com/wiki/System_Page).

**Grow a Garden** offers Music, SFX, Gear, Crop, and Visual (particle/weather/UI animation performance) options, though the full official settings list is UNVERIFIED. Source: [growagarden.miraheze.org](https://growagarden.miraheze.org/wiki/Main_Page).

**Anime Pixel Legends** offers audio (Music/SFX), Auto-combat/Battle Speed automation, and combat display options, though exact menu labels are UNVERIFIED. Source: [anime-pixel-legends.fandom.com](https://anime-pixel-legends.fandom.com/).

### Most requested settings (DevForum and Reddit)
Players and developers most often ask for granular graphics controls (separate toggles/sliders for render distance, shadows, bloom, texture quality, and resolution scaling) instead of Roblox's single 1 to 10 quality bar ([reddit.com](https://www.reddit.com/r/roblox/comments/1kcpdw3/roblox_needs_an_advanced_graphics_settings_option/)). Developers also frequently build custom "Low Graphics Mode" buttons ([devforum.roblox.com](https://devforum.roblox.com/t/low-graphic-mode-button-in-game/2017539)) and separate Master, Music, and SFX sliders ([devforum.roblox.com](https://devforum.roblox.com/t/volume-control-settings/3822574)).

## 2. Roblox accessibility guidance and readable settings

Roblox's [Accessibility guidelines](https://create.roblox.com/docs/production/publishing/accessibility) cover four areas:
1. **Text size:** Support player text scaling using `AutomaticSize`, `TextWrapped`, and `TextService:GetTextBoundsAsync()`. Note that `TextScaled = true` ignores `PreferredTextSize`, while `UITextSizeConstraint` bounds are respected.
2. **Contrast:** Avoid low-contrast text and backgrounds. Developers can validate contrast ratios (1.0 to 21.0) with `Color3:GetContrastRatio(other)` ([devforum.roblox.com](https://devforum.roblox.com/t/build-accessible-ui-faster-new-color3-contrast-luminance-methods/4974212)).
3. **Colorblindness:** Over 5% of people have color vision deficiency, so never use color alone to convey state; pair colors with icons, shapes, patterns, or labels.
4. **Reduced motion:** Tone down non-essential camera shake, flashing, and continuous animations when requested.

Games can read player preferences from [`GuiService`](https://create.roblox.com/docs/reference/engine/classes/GuiService) and [`StyleQuery`](https://devforum.roblox.com/t/introducing-accessibility-settings/2723187):
- `GuiService.PreferredTextSize`: Returns `Medium`, `Large`, `Larger`, or `Largest`.
- `GuiService.PreferredTransparency`: Float where `1` is default transparency and `0` is opaque; multiply a frame's default `BackgroundTransparency` by this value and listen via `GetPropertyChangedSignal`.
- `GuiService.ReducedMotionEnabled`: Boolean indicating the player enabled Reduce Motion.

From [`UserGameSettings`](https://create.roblox.com/docs/reference/engine/classes/UserGameSettings), client scripts can read `SavedQualityLevel` ([`Enum.SavedQualitySetting`](https://create.roblox.com/docs/reference/engine/enums/SavedQualitySetting), levels 1 to 10 or `Automatic`). `MasterVolume` and `GraphicsQualityLevel` exist on `UserGameSettings` but require `RobloxScriptSecurity` and cannot be read by normal game scripts.

## 3. Simulator UI button style (2025 to 2026)

Simulator buttons rely on `UICorner` for rounded edges (scaled for mobile responsiveness rather than fixed offsets) and `UIStroke` for outlines, typically 2 to 5 px on stylized buttons and 1 to 3 px on flat panels ([devforum.roblox.com](https://devforum.roblox.com/t/ui-design-starter-guide/53461), [devforum.roblox.com](https://devforum.roblox.com/t/uistroke-x-uigradient-is-a-great-combo-heres-why/1463030)). Developers pair `UIGradient` inside buttons (lighter top, darker bottom for glossy depth) and nested inside a white `UIStroke` for glowing or fading borders ([devforum.roblox.com](https://devforum.roblox.com/t/uistroke-x-uigradient-is-a-great-combo-heres-why/1463030)). Drop shadows historically used 9-sliced images or offset frames, while newer Roblox UI capabilities add native drop shadows and per-corner rounding ([devforum.roblox.com](https://devforum.roblox.com/t/full-release-new-ui-capabilities-shadows-individual-corners/4636263)).

`Fredoka` (formerly `Fredoka One`) and `Luckiest Guy` remain staples for playful simulator headers and buttons, though heavy `UIStroke` on `Luckiest Guy` can cause character overlap artifacts; `Builder Sans` and `Gotham` are preferred for stats and smaller labels ([devforum.roblox.com](https://devforum.roblox.com/t/first-attempt-at-ui-design/1481275), [devforum.roblox.com](https://devforum.roblox.com/t/where-can-i-find-good-fonts/1776428)). Specific 2025 to 2026 DevForum guides quantifying `Cartoon` font usage, icon styles, or green-buy/red-close color coding are UNVERIFIED.

For press animations, DevForum guides recommend placing a `UIScale` child inside a button with `AnchorPoint` `(0.5, 0.5)` so layouts stay intact, then tweening `UIScale.Scale` from `1` to `0.9` on `MouseButton1Down` using `TweenInfo.new(0.1, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)` and resetting to `1` on `MouseButton1Up` or `MouseLeave` ([devforum.roblox.com](https://devforum.roblox.com/t/how-can-i-implement-a-tween-within-my-gui-please-help/2655877/20)).
