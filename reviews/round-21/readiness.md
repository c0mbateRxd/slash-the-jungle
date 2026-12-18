# Round 21 Implementation Readiness Review

Lens: `docs/egm/personas/implementation_readiness.md` (actionability, schema/data safety, cross-file contradictions, builder guesswork).
Guardrails: all 8 GrassChopper-edge guardrails in `docs/gdd/00-master.md` hold; no rule, number, or product breaks them or Roblox's May 2026 paid-random-items rules.

## Findings

### 1. Major — `StarterPack` repeat-purchase guard missing in `Receipts.luau`
- **Files**: `docs/gdd/05-monetization.md` (Developer products table), `docs/gdd/09-tech-architecture.md` (Receipts), `design_draft.md` (#17 `src/server/Receipts.luau`), `docs/designs/slash-the-jungle-v1.md` (#17).
- **What is wrong**: `StarterPack` (49 R$ for Kaida Emberfang + 500 Crystals, or hero only in restricted markets) is marked `once` in `05-monetization.md`, and `design_draft.md` #17 notes it is granted even after its 24 h timer expires. However, neither `09-tech-architecture.md` nor `design_draft.md` #17 specifies checking `StarterPack.bought == false` in `Receipts.luau`. Because any Roblox client can invoke `MarketplaceService:PromptProductPurchase` for a Developer Product ID directly, an exploiter could buy the 49 R$ Starter Pack repeatedly for 500 Crystals per 49 R$ (2.7× cheaper per Crystal than the 79 R$ 300-Crystal pack).
- **Concrete fix**: In `09-tech-architecture.md` (Receipts) and `design_draft.md` #17, specify that `Receipts` checks `not profile.Data.StarterPack.bought` before granting `starter`; if `StarterPack.bought` is already `true`, log a `warn()` (with session id and `JobId`), skip the hero/Crystal grant, and return `PurchaseGranted` so Roblox does not retry forever.

### 2. Minor — `tools/economy.json` move vs. copy contradiction in `conductor/workflow.md`
- **Files**: `conductor/workflow.md` (line 4), `docs/gdd/09-tech-architecture.md` (line 19), `design_draft.md` (#2 `src/shared/Config/Economy.json`).
- **What is wrong**: `09-tech-architecture.md` and `design_draft.md` #2 state that `tools/economy.json` is **moved** to `src/shared/Config/Economy.json` at M1 and `tools/econ_sim.py` updates its path constant in the same commit. `conductor/workflow.md` line 4 still says `Numbers change only in tools/economy.json (copied to src/shared/Config/Economy.json at build)`, which would make an M1/M2 builder maintain two copies or leave `econ_sim.py` pointing at a stale file.
- **Concrete fix**: Update `conductor/workflow.md` line 4 to: `Numbers change only in src/shared/Config/Economy.json (moved from tools/economy.json at M1)`.

### 3. Minor — `RedeemedCodes` key normalization not stated
- **Files**: `docs/gdd/08-liveops-events.md` (line 34), `docs/gdd/09-tech-architecture.md` (line 112), `design_draft.md` (#15 `src/server/Economy.luau`).
- **What is wrong**: `08-liveops-events.md` specifies case-insensitive code matching, and `09-tech-architecture.md` specifies `RedeemedCodes` as a `{[key] = true}` map, but neither states that the key stored in `RedeemedCodes` is normalized (e.g., `string.upper(code)`). Storing the raw input string would allow redeeming `"slash"` and `"SLASH"` twice.
- **Concrete fix**: Add `normalize code with string.upper for both lookup and RedeemedCodes storage` to `design_draft.md` #15 (`redeemCode`).

### 4. Minor — Stale rarity-palette file reference in `04-economy-progression.md`
- **Files**: `docs/gdd/04-economy-progression.md` (Rebirth, line 29), `docs/gdd/06-ux-hud-offers.md` (line 55).
- **What is wrong**: `04-economy-progression.md` says Rebirth cosmetic colours are `taken from the rarity palette in 12 (Rare to Secret)`, whereas the rarity hex tokens live in `06-ux-hud-offers.md` (`#3B82F6`, `#A855F7`, `#F5B700`, `#EF4444`, `#FF4D4D...`), not `12-art-style.md`.
- **Concrete fix**: Change `in 12` to `in 06` in `docs/gdd/04-economy-progression.md` line 29.
