# UI, Chat, Number Formatting, and Rojo Reference Shelf

Checked: 2026-12-18. All official Roblox docs pages (`last_updated: 2026-12-18`), Rojo v7 docs, and GitHub repositories were inspected directly. Items not confirmed in a live Studio sync are marked **UNVERIFIED**.

---

## 1. TextChatService `OnIncomingMessage` & Chat Tags

Serves `src/client/` chat tag handler (using `Economy`'s public Player attributes `IsVip`, `Rebirths` from `09-tech-architecture.md`).

| Need | Source (URL) | Type | Trust | Key facts |
|---|---|---|---|---|
| Chat message callback & single-binding rule | [TextChatService](https://create.roblox.com/docs/reference/engine/classes/TextChatService) | official (2026-12-18) | high | `TextChatService.OnIncomingMessage(message: TextChatMessage): Tuple` runs on **client only** (LocalScript). Fires **twice** for the sender (once locally, once after server filter). Runs before `TextChannel.OnIncomingMessage`. Must be assigned **once** in source code (multiple bindings overwrite non-deterministically). Skipped if `PlatformIntegratedChat` is `Enum.RolloutState.Enabled`. |
| Prefix & rich-text tag override | [TextChatMessageProperties](https://create.roblox.com/docs/reference/engine/classes/TextChatMessageProperties) | official (2026-12-18) | high | Create via `Instance.new("TextChatMessageProperties")`. Properties: `PrefixText : string`, `Text : string`, `Translation : string`. Prepend rich text tags to `message.PrefixText`, e.g. `props.PrefixText = "<font color='#FFD700'>[VIP]</font> " .. message.PrefixText`, then `return props` (or `return nil` to leave unchanged). |
| Sender lookup & default channel behavior | [TextChatMessage](https://create.roblox.com/docs/reference/engine/classes/TextChatMessage) | official (2026-12-18) | high | Check `message.TextSource` (nil for system messages) and resolve `Players:GetPlayerByUserId(message.TextSource.UserId)` before reading attributes (`IsVip`, `Rebirths`). Default `RBXGeneral` channel already wraps player names in `<font color>` tags inside `message.PrefixText`. |
| Chat window defaults | [Customize the chat window](https://create.roblox.com/docs/chat/customizing-in-experience-text-chat) | official (2026-12-18) | high | `ChatWindowConfiguration` defaults: `FontFace` `BuilderSansMedium`, `TextSize` `14`, `BackgroundTransparency` `0.3`, `HorizontalAlignment` `Left`, `VerticalAlignment` `Top`. Keep top-left clear in `Hud.luau` (`06-ux-hud-offers.md`). |

---

## 2. BillboardGui Overhead UI

Serves `src/client/Pools.luau` (24 pooled damage-text `BillboardGui`s, `MaxDistance` set) and `LaneView.luau` / `Fx.luau` (`09-tech-architecture.md`, `06-ux-hud-offers.md`).

| Need | Source (URL) | Type | Trust | Key facts |
|---|---|---|---|---|
| Distance culling & occlusion | [BillboardGui](https://create.roblox.com/docs/reference/engine/classes/BillboardGui) | official (2026-12-18) | high | `MaxDistance : number` (`float`, default `0` / `inf` = unlimited): hides billboard beyond camera distance; always set a finite stud cap for pooled damage text. `AlwaysOnTop : boolean` (default `false`): when `true`, renders over 3D geometry, matches `ScreenGui` colors, sharpens text on high-DPI screens, and ignores `LightInfluence` / `Brightness`. |
| Positioning, anchoring & sizing | [BillboardGui](https://create.roblox.com/docs/reference/engine/classes/BillboardGui) | official (2026-12-18) | high | `Adornee : Instance` (Part or Attachment; avoids reparenting pooled billboards). `StudsOffset : Vector3` (camera-relative) vs `StudsOffsetWorldSpace : Vector3` (world axes). `SizeOffset : Vector2` (default `(0, 0)` center; `(0.5, 0.5)` bottom-left). `Size : UDim2` uses scale in **studs** and offset in **pixels** (use pixel offset + fixed `TextSize`, no `TextScaled`, per `06`). |

---

## 3. ScreenGui Layout (`UIListLayout`, `UIGridLayout`, `AutomaticSize`, `UIAspectRatioConstraint`)

Serves `src/client/Hud.luau`, `Theme.luau`, and `Panels/*.luau` (`06-ux-hud-offers.md`, `09-tech-architecture.md`).

| Need | Source (URL) | Type | Trust | Key facts |
|---|---|---|---|---|
| Safe-area insets & stacking | [ScreenGui](https://create.roblox.com/docs/reference/engine/classes/ScreenGui) / [ScreenInsets](https://create.roblox.com/docs/reference/engine/enums/ScreenInsets) | official (2026-12-18) | high | `ScreenGui.ScreenInsets : Enum.ScreenInsets`: `None` (0), `DeviceSafeInsets` (1), `CoreUISafeInsets` (2), `TopbarSafeInsets` (3). `06-ux-hud-offers.md` mandates `CoreUISafeInsets` on every interactive `ScreenGui` so HUD and panels clear mobile notches and the 44 px Roblox top bar. `DisplayOrder : number` (`int`) orders multiple `ScreenGui`s. `IgnoreGuiInset` is superseded by `ScreenInsets` (`can_save: false`). |
| Row/column & flex lists | [UIListLayout](https://create.roblox.com/docs/reference/engine/classes/UIListLayout) | official (2026-12-18) | high | Inherits `UIGridStyleLayout` (`FillDirection`, `SortOrder`, `HorizontalAlignment`, `VerticalAlignment`). Key properties: `Padding : UDim`, `Wraps : boolean`, `HorizontalFlex : Enum.UIFlexAlignment`, `VerticalFlex : Enum.UIFlexAlignment`, `ItemLineAlignment : Enum.ItemLineAlignment`. Overrides child `Position` and `Rotation`. |
| Hero Index & card grids | [UIGridLayout](https://create.roblox.com/docs/reference/engine/classes/UIGridLayout) | official (2026-12-18) | high | Key properties: `CellSize : UDim2` (default `{0, 100}, {0, 100}`), `CellPadding : UDim2` (default `{0, 5}, {0, 5}`), `FillDirectionMaxCells : number` (`int`), `StartCorner : Enum.StartCorner`, plus read-only `AbsoluteCellCount : Vector2` and `AbsoluteCellSize : Vector2`. Overrides child `Size` and `Position`. |
| Dynamic container sizing | [AutomaticSize](https://create.roblox.com/docs/reference/engine/enums/AutomaticSize) | official (2026-12-18) | high | `GuiObject.AutomaticSize : Enum.AutomaticSize`: `None` (0), `X` (1), `Y` (2), `XY` (3). Pair fixed `TextSize` (min 16 px) with `AutomaticSize` for buttons, chips, and toast labels (`06-ux-hud-offers.md`). |
| Aspect-ratio lock for icons/cards | [UIAspectRatioConstraint](https://create.roblox.com/docs/reference/engine/classes/UIAspectRatioConstraint) | official (2026-12-18) | high | Properties: `AspectRatio : number` (`float`, width/height; e.g. `1` for square hero cards), `AspectType : Enum.AspectType`, `DominantAxis : Enum.DominantAxis`. Preserves cell proportions inside `UIGridLayout` across phone, tablet, and desktop. |

---

## 4. Rich Text Markup

Serves `Hud.luau`, `Panels/*.luau`, `TextChatService` tags, and update notes (`06-ux-hud-offers.md`).

| Need | Source (URL) | Type | Trust | Key facts |
|---|---|---|---|---|
| Enabling & supported tags | [Rich text markup](https://create.roblox.com/docs/ui/rich-text) | official (2026-12-18) | high | Enable `RichText = true` on `TextLabel`, `TextButton`, or `TextBox`. Tags are XML-like and must close in reverse nesting order. Supported: `<b>`, `<i>`, `<u>`, `<s>`, `<br/>`, `<uppercase>`/`<uc>`, `<smallcaps>`/`<sc>`, `<mark color="" transparency="">`, `<!-- -->`. |
| Inline `<font>` & `<stroke>` styling | [Rich text markup](https://create.roblox.com/docs/ui/rich-text) | official (2026-12-18) | high | `<font>` supports `color` (`#HEX` or `rgb(r,g,b)`), `size`, `face`, `family` (`rbxasset://fonts/families/...`), `weight` (`Thin`–`Heavy` or `100`–`900`), `transparency`. `<stroke>` supports `color`, `thickness`/`th`, `transparency`/`tr`, `joins` (`"round"`, `"bevel"`, `"miter"`), `sizing` (`"fixed"`, `"scaled"`). |
| Escaping & localization caveat | [Rich text markup](https://create.roblox.com/docs/ui/rich-text) | official (2026-12-18) | high | Escape literal characters in dynamic strings (player names, chat, codes): `<` → `&lt;`, `>` → `&gt;`, `"` → `&quot;`, `'` → `&apos;`, `&` → `&amp;`. **Warning:** Roblox AutoLocalize strips rich text tags from translated strings; re-apply tags in code or disable `AutoLocalize` on formatted labels. |

---

## 5. Number Formatting Suffix Modules (Open Source)

Serves `src/shared/Format.luau` (`1.25T` suffix formatting in `09-tech-architecture.md` and `06-ux-hud-offers.md`).

| Need | Source (URL) | Type | Trust | Key facts |
|---|---|---|---|---|
| Production-grade suffix formatter | [Blockzez/RobloxFormatNumber](https://github.com/Blockzez/RobloxFormatNumber) | repo (BSD-2-Clause, 17 stars, pushed 2022-11-10) | high | Full Luau number formatter (`NumberFormatter.with()`, `NumberFormatter:Format(value)`). Supports custom suffix tables via `Notation.compactWithSuffixThousands(suffixTable: {string})`, handles negatives, `NaN`, `inf`, rounding modes, and decimals. Note: `suffixTable` does not respect `__index` or `__len` metamethods. |
| Lightweight simulator suffix reference | [2328312928-commits/roblox-number-format](https://github.com/2328312928-commits/roblox-number-format) | repo (MIT, 0 stars, pushed 2026-10-25) | medium | Pure Luau module targeting Roblox simulator UIs (`1.5K`, `3.45M`, `2Qa`…`Vg`), handles rollover (`999,950` → `1M` instead of `1000K`), commas, time, and percentages. Useful as a minimal pattern reference if `Format.luau` stays a single small file without external dependencies. |

---

## 6. Rojo 7.x Project Format & Docs

Serves `default.project.json`, `src/` layout, `Economy.json` / `Parity.json`, and Studio property setup (`09-tech-architecture.md`, `13-toolchain.md`).

| Need | Source (URL) | Type | Trust | Key facts |
|---|---|---|---|---|
| Rojo 7.8.0 release target | [rojo-rbx/rojo v7.8.0](https://github.com/rojo-rbx/rojo/releases/tag/v7.8.0) | official repo release (MPL-2.0, 2026-12-16) | high | Latest v7 release (`v7.8.0`, 2026-12-16), matching `13-toolchain.md`. Note: 7.8 changed `rojo upload` Open Cloud endpoints. |
| Project schema, `$path`, `$properties`, `$ignoreUnknownInstances` | [Rojo v7 Project Format](https://rojo.space/docs/v7/project-format/) | official (Rojo v7) | high | Top-level fields: `name` (required), `tree` (required), `emitLegacyScripts` (optional bool, default `true`). Inside `tree`: `$className` (optional for services or when `$path` is set), `$path` (relative path), `$properties` (implicit values inferred from Roblox API, or explicit `{"Bool": true}`), `$ignoreUnknownInstances` (default `false` when `$path` is set, `true` otherwise). |
| Service `$properties` support | [Rojo v7 Properties](https://rojo.space/docs/v7/properties/) | official (Rojo v7) | high | Supports `Bool` (`Workspace.StreamingEnabled`), `Int32` (`Players.MaxPlayers`), `Enum` (string enum item name, e.g. `"Voxel"`), `Color3`, `Vector3`, `Attributes`. Note: `Workspace.PlayerScriptsUseInputActionSystem = "Enabled"` via `$properties` is **UNVERIFIED** in live Rojo 7.8.0 sync (keep the Studio checklist fallback noted in `09-tech-architecture.md`). |
| `init` scripts & JSON-to-ModuleScript | [Rojo v7 Sync Details](https://rojo.space/docs/v7/sync-details/) | official (Rojo v7) | high | `init.luau` / `init.server.luau` / `init.client.luau` convert their parent directory into a `ModuleScript` / `Script` / `LocalScript` (at most one `init` script per folder). `*.json` (excluding `.project.json`, `.model.json`, `.meta.json`) syncs as a `ModuleScript` returning the parsed Luau table—how `Economy.json` and `Parity.json` work for both `Formulas.luau` and `tools/econ_sim.py`. |

---

## 7. Open-Source Vanilla Luau Rojo Game Repos (Layout Reference)

Serves `src/` structure and module boundaries (`09-tech-architecture.md`).

| Need | Source (URL) | Type | Trust | Key facts |
|---|---|---|---|---|
| Official Roblox Rojo template & CI/CD layout | [Roblox/place-ci-cd-demo](https://github.com/Roblox/place-ci-cd-demo) | official repo (MIT, 45 stars, pushed 2024-09-17) | high | Clean vanilla Luau Rojo layout: `src/shared` → `ReplicatedStorage.Shared`, `src/server` → `ServerScriptService.Server`, `src/client` → `StarterPlayer.StarterPlayerScripts.Client`, plus service `$properties` (`Workspace`, `Lighting`, `SoundService`) in `default.project.json`. Matches our `09-tech-architecture.md` tree. |
| Production-oriented vanilla Rojo template | [rodrigo-guerraa/roblox-hub](https://github.com/rodrigo-guerraa/roblox-hub) | repo (MIT, 44 stars, pushed 2026-12-16) | high | `template/` shows a current (Dec 2026) vanilla Luau Rojo layout (`src/client`, `src/server`, `src/shared`, `tests/`, `tools/`, `default.project.json`) with `$ignoreUnknownInstances: true` on `Workspace` and `Models` for Studio-built assets alongside code. |
| Small end-to-end vanilla Luau game | [tacinbau/roblox-game-01](https://github.com/tacinbau/roblox-game-01) | repo (NOASSERTION / no license, 0 stars, pushed 2026-11-15) | low | Complete small 2D arcade game in vanilla Luau (`src/client`, `src/server`, `src/shared`) with custom HUD and server-authoritative state. Reference for small-scope file organization only; do not copy code due to missing license. |

---

## Gaps

1. **Rojo 7.8.0 live-sync of `Workspace.PlayerScriptsUseInputActionSystem` and `Players.MaxPlayers`:** Not tested against a live Studio session; whether `rbx-dom` in Rojo 7.8.0 recognizes `PlayerScriptsUseInputActionSystem` or requires manual Studio setting is **UNVERIFIED**.
2. **High-star playable vanilla Luau simulator repo:** No actively maintained, permissively licensed (MIT/Apache-2.0), high-star full simulator game in pure vanilla Luau (without Knit/Flamework/Wally) was found; `Roblox/place-ci-cd-demo` and `rodrigo-guerraa/roblox-hub` cover the project layout instead.
