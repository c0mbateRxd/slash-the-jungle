# Localization hygiene (AutoLocalize)

## Rule

Roblox automatic translation (AutoLocalize) runs on every TextLabel, TextButton and TextBox. In the client UI (`src/client/**`):

- A label that shows a runtime value gets `AutoLocalize = false` where it is created. Runtime values are numbers, timers, damage numbers, currency counts, percentages, player names, and hero or pet display names.
- A static UI string stays `AutoLocalize = true` (the default).
- A sentence built by concatenating pieces (`..`) moves to a template in `src/shared/Config/Strings.luau`, filled with `string.format` (`%s` / `%d`). This follows the existing `Strings.summon.bonusIn = "Bonus Roll in %d"` style. There is no `{placeholder}` helper in the project.
- A helper that builds labels for both static and runtime text sets the flag at the call site that shows runtime text. The helper itself keeps the default.
- A button's visible face label follows the button: `HubMenu.makeButton` mirrors `AutoLocalize` from the button to its face label.

## Files touched

Client (`src/client/`):

- `Features/AdminPanel.luau`: QA buttons (flag). Hero equip label as a template (`admin_equip`). Reveal labels as templates.
- `Features/BasePlotsView.luau`: plot billboard, window heading, unlock button, hero rows.
- `Features/HubMenu.luau`: button face label mirrors `AutoLocalize`.
- `Features/IndexPanel.luau`: window heading, hero name, badges, milestone line. The `text` helper now returns its label.
- `Features/JoinCard.luau`: "While you were away" line.
- `Features/MegaPodView.luau`: status line (countdowns).
- `Features/MorePanel.luau`: daily reward line, update notes (template), code status, setting buttons.
- `Features/OfferCards.luau`: offer body text, Robux price button.
- `Features/PetsView.luau`: pet rows, odds line, pet count heading.
- `Features/PlaytimeView.luau`: hub pill, chest button, milestone rows.
- `Features/ShopPanel.luau`: card text and price button, "Summon odds" (template), trait scroll section title (static string).
- `Features/SquadPanel.luau`: heading, dojo line, hero rows, trait odds, "Now" line, rolled line and Use/Keep buttons (templates).
- `Features/SquadView.luau`: ultimate charge label.
- `Features/SummonPanel.luau`: details lines (the disclaimer stays translatable), featured, banner, bonus and pity labels, Elixir button, count buttons, status line, heading. The failure message is a template.
- `Features/SummonReveal.luau`: card name and info labels; shiny name as a template.
- `Features/SummonStage.luau`: name, odds and tags labels. The rarity title stays translatable.
- `Features/UnlockBanner.luau`: banner label; zone, tier and hero titles as templates. The hero prefix check reads from the same template.
- `Fx.luau`: damage number label.
- `Hud.luau`: currency and bag labels, Spore label, recall button, rebirth gain and price lines, rebirth resets line (template), upgrade card title, price and Buy Max buttons.
- `Style.luau`: floating "+N" labels.
- `World.luau`: distance signs (flag at the call site); Deep Marsh sign as a template.

Shared:

- `src/shared/Config/Strings.luau`: new keys `trait_scrolls`, `rebirth_resets`, `deep_marsh_sign`, `trait_rolled`, `trait_use`, `trait_keep`, `update_notes`, `admin_reveal`, `admin_reveal_shiny`, `admin_equip`, `hero_shiny`, `summon_odds`, `new_zone`, `blade_tier_unlock`, `new_hero`, and `summon.failedReason`.

## Left as is, on purpose

- Static literals (`"Claim"`, `"Buy"`, `"Collect"`, `"Tap to continue"`, `"Settings"`, tutorial prompts in `Ftue.luau`, and the loading text in `Loader.client.luau`) keep the default.
- Placeholder text that is overwritten every frame (`Strings.coins .. ": 0"`, `"Bag: 0"`) is still a concatenation. The label is flagged, so the text it shows is never translated.
- Some labels are flagged for their runtime content even though part of their text is static. Those static parts lose translation: Hud upgrade card title (carries the level), Hud "Buy Max", ShopPanel card text (including "Skips every summon reveal."), BasePlotsView "Remove hero" and "Unlock the earlier plots first", MorePanel setting buttons (On/Off words), MorePanel code status (error messages), PlaytimeView rows and chest "Claim/Claimed", PetsView rows, all AdminPanel buttons. Fixing them needs one label per part (a static label and a runtime label). Not done here: it changes layout.

## Check

`rojo build -o build.rbxlx` and `selene src` pass (0 errors, 0 warnings, 0 parse errors). No Studio run was done for this change; the `World.selfTest` sign asserts still hold by string comparison (`"150m\nDeep Marsh"`).
