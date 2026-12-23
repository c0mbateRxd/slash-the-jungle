# Backdoor scan record

Run in Studio (Edit DataModel, place v98) on 2026-12-23 with the Studio MCP `script_grep` and a script census.

| Check | Result |
|---|---|
| `require(<number>)` (remote module load) | 0 matches |
| `getfenv` | 0 matches |
| `loadstring` | 0 matches |
| Scripts in the place | 95, all under ServerScriptService, ReplicatedStorage.Shared, ReplicatedFirst or StarterPlayer (Rojo roots) |
| Scripts anywhere else (inserted models, Workspace, Assets) | 0 |
| `Players.BanningEnabled` | true |

Inserted assets (weapons, VFX kit, pets, boss and gem pod meshes) carry no scripts: each was stripped on insert.
Re-run this before every publish that inserts a Creator Store or generated asset.
