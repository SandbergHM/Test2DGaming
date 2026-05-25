# Test2DGaming — Claude Code Guidelines

Godot 4.6 physics-based action roguelike written in GDScript.

## GDScript Style

- Use strict typing everywhere: explicit types on variables, parameters, and return values. Use `const MAX_HP: int = 100`, not bare `:=` for constants.
- Call `super()` in lifecycle functions only when the **parent GDScript** defines that method — not for bare engine bases like Node or Control.
- Use `@onready` annotations instead of assigning node references inside `_ready()`.
- Prefer composition over inheritance.
- Use signals for loose coupling between nodes.
- Keep methods under 30 lines when possible.
- Group related properties and methods together in a file.

## Naming Conventions

| Thing | Convention | Example |
|---|---|---|
| Files | snake_case | `player_character.gd`, `main_menu.tscn` |
| Classes (`class_name`) | PascalCase | `PlayerCharacter` |
| Variables & functions | snake_case | `health_points`, `move_player()` |
| Constants | ALL_CAPS_SNAKE_CASE | `MAX_HEALTH` |
| Enum types | PascalCase | `EnemyState` |
| Enum values | ALL_CAPS_SNAKE_CASE | `ENEMY_STATE_IDLE` |
| Nodes in the scene tree | PascalCase | `PlayerCharacter`, `MainCamera` |
| Signals | snake_case, past tense | `health_depleted`, `enemy_defeated` |

## Signals

- Name signals to describe the event that occurred, not a command (past tense: `health_depleted`, not `deplete_health`).
- Declare typed signals: `signal item_collected(item_name: String)`.
- Connect signals in code for dynamic nodes; use the editor for static relationships.
- Don't overuse signals — reserve them for meaningful events, not high-frequency per-frame updates.
- Pass only the data the receiver needs; avoid passing entire node references.
- Use the `EventBus` autoload for global signals that need to reach distant nodes.
- Always disconnect signals when nodes are freed to prevent memory leaks.

## Scene Organization

- Keep scene tree depth minimal.
- Use scene inheritance for reusable components.
- Clean up properly on `queue_free()` / `_exit_tree()`.
- Use `SubViewport` sparingly — it has a real performance cost.
- When creating a new scene, give step-by-step node setup instructions rather than raw `.tscn` source.

## Resource Management

- Use `preload()` for essential resources, `load()` for optional ones.
- Unload unused assets; implement cleanup in `_exit_tree()`.

## Performance

- Prefer direct node references over `get_tree().get_first_node_in_group(...)` for hot paths — cache references and invalidate on phase change.
- Use object pooling for frequently spawned objects (projectiles).
- Use physics layers to minimize collision checks.
- Prefer packed arrays (`PackedVector2Array`, etc.) over generic `Array` where applicable.

## Error Handling

- Use `assert()` for invariants that should never be violated in development.
- Implement graceful fallbacks for missing resources rather than crashing.
- Wrap `push_error` / `push_warning` in the project's `Log` helper (planned in tech debt) so errors appear in `user://run.log`.

## TileMap

- `TileMap` is deprecated in Godot 4 — use `TileMapLayer` nodes instead.
- To migrate an existing TileMap: use the "Extract TileMap layers" option in the TileMap bottom panel.
- Use `TileMapLayer.get_navigation_map()` for navigation queries.

## Project-Specific Conventions

- All balance constants live in `scripts/run/run_balance.gd` — put tunable numbers there, not scattered inline.
- New spells, relics, enemies, and upgrades follow the registry pattern (`spell_registry.gd`, `relic_registry.gd`, `enemy_registry.gd`, `upgrade_pool.gd`). Add a definition class entry; don't hardcode behavior.
- Autoloads: `RunManager`, `MetaProgression`, `GameAudio`, `RunDifficulty`, `RunDifficultySettings`, `RunLoadoutSettings`. Prefer signaling through these over direct scene coupling.
