# Round 16 Review — Zoom-Out (Skeptical Architect)

## Findings

### 1. [Major] Over-engineered Mega-Pod anti-griefing state machine (7 keys for a 90 s minigame)
- **Files & Sections:** `docs/gdd/01-core-loop.md` (Mega-Pod), `docs/gdd/09-tech-architecture.md` (Mega-Pod rules), `tools/economy.json` (`megapod`).
- **What is wrong:** Carrying tracks 3 drop conditions (idle `< 0.1 m` in `3 s`, progress `< 2 m` in `5 s`, backward `> 1.5 m`) and 2 cooldowns (`regrab_cooldown_s = 1`, `grief_regrab_s = 5`). Stepping 1.6 m backward on pickup immediately triggers a 5 s penalty.
- **Concrete fix:** Replace all 3 drop checks and both cooldowns with one rule: drop if the carrier moves `< 2 m` closer to the hub in `5 s` (`progress_window_s = 5`, `progress_min_m = 2`), with one `regrab_cooldown_s = 3`. Cut `drop_after_idle_s`, `idle_move_m`, `backward_drop_m`, and `grief_regrab_s`.

### 2. [Major] Contradictory teleport grace rules (`0.5 s` vs `2 s / 2 m`)
- **Files & Sections:** `docs/gdd/02-combat-math.md` (Server checks), `design_draft.md` (item 13), `tools/economy.json` (`units`).
- **What is wrong:** `02` ignores reported positions until within `2 m` (`teleport_arrive_m`) for up to `2 s` (`teleport_grace_max_s`), whereas `design_draft.md` says "0.5 s grace" and `economy.json` keeps an unused `teleport_grace_s = 0.5`.
- **Concrete fix:** Standardize on `teleport_arrive_m = 2` and `teleport_grace_max_s = 2` in `design_draft.md`; delete `teleport_grace_s`.

### 3. [Major] Autopilot thorn-avoidance numbers missing from `economy.json` and ambiguous on retreat
- **Files & Sections:** `docs/gdd/01-core-loop.md` (Auto-Delve), `design_draft.md` (item 21).
- **What is wrong:** `1.5 m` (stop-short distance) and `[x − 1 m, x + 4 m]` (jump-exclusion window) exist only in prose (`00-master.md` rule 7 violation). `design_draft.md` says "every window is mirrored" on retreat without giving the mirrored bounds, or what happens if a wave arrives while already inside the window.
- **Concrete fix:** Add `autopilot_thorn_stop_m: 1.5`, `autopilot_thorn_window_ahead_m: 4`, `autopilot_thorn_window_behind_m: 1` to `economy.json`. Specify in `01` that on retreat (`v = −8 m/s`) the window around thorn `tx` is `[tx − 4 m, tx + 1 m]`, and if already inside it, Autopilot walks out without jumping.

### 4. [Major] `PendingKeepLootBag` FTUE suppression contradicts between join and live delve
- **Files & Sections:** `docs/gdd/06-ux-hud-offers.md` (Offers, rule 1), `docs/gdd/01-core-loop.md` (3-minute loop), `design_draft.md` (item 13).
- **What is wrong:** `06` suppresses a saved `PendingKeepLootBag > 0` on join while `FirstBankDone` is false, while `01` and `design_draft.md` open Keep Loot on any `outOfSpore` with `bag > 0` regardless of `FirstBankDone`.
- **Concrete fix:** Gate `PendingKeepLootBag` and Keep Loot in `Lane.outOfSpore` on `FirstBankDone == true` (if false, drop the bag with `0` saved so FTUE never shows a 29 R$ prompt).

### 5. [Minor] `Theme.luau` accessibility scaling lacks numbers
- **Files & Sections:** `docs/gdd/06-ux-hud-offers.md` (Settings / Visual style), `design_draft.md` (item 23).
- **What is wrong:** `GuiService.PreferredTextSize` is a 4-value Enum (`Normal`, `Large`, `Larger`, `Largest`), not a number, and `PreferredTransparency` is `0..1`. Saying "scales text" and "multiplies panel background transparency" leaves the builder guessing scale multipliers and the transparency formula.
- **Concrete fix:** Add `text_scale: {Normal: 1.0, Large: 1.15, Larger: 1.3, Largest: 1.5}` to `economy.json` and state the `BackgroundTransparency` formula in `06`, or drop both in V1 (YAGNI).

### 6. [Minor] Hero look & schema mismatch + stale placeholder in `03`
- **Files & Sections:** `docs/gdd/03-heroes-summons.md` (Look), `docs/gdd/09-tech-architecture.md` (`Heroes.luau`), `docs/gdd/12-art-style.md` (Direction).
- **What is wrong:** `03` mentions "1–2 accessory shapes" and "The art research report may change this; see 12-art-style.md", while `09` `Heroes.luau` has `{id, name, rarity, template, palette, hair}` (no `accessories`) and `12` uses only hair tufts and decal faces.
- **Concrete fix:** Remove "1–2 accessory shapes" and the stale placeholder from `03`.

### 7. [Minor] Simulator-only and unused keys in `tools/economy.json`
- **Files & Sections:** `tools/economy.json` (`owned`, `megapod.column_offset_m`, `units.teleport_grace_s`).
- **What is wrong:** `economy.json` becomes `src/shared/Config/Economy.json` at M1, shipping simulator-only `"owned": []` and unused `"column_offset_m": 1` into `ReplicatedStorage`.
- **Concrete fix:** Remove `column_offset_m` and `teleport_grace_s`; keep `owned` as a local variable in `econ_sim.py`.

## Builder Decisions Still Unspecified
1. **Autopilot retreat window & trapped-under-thorn fallback** (Finding 3).
2. **Keep Loot behaviour before `FirstBankDone`** (Finding 4).
3. **`PreferredTextSize` scale values & `PreferredTransparency` formula** (Finding 5).
4. **Teleport grace rule (`0.5 s` vs `2 s / 2 m`)** (Finding 2).
5. **Whether `Heroes.luau` needs an `accessories` field** (Finding 6).
