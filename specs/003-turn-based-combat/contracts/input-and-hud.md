# Contract: Input and HUD of the Combat Demo

Changes to [Spec 002 contracts/input-and-hud.md](../../002-linked-maps/contracts/input-and-hud.md). Revised on
2026-12-14 for the shared selection (research.md R13, R14): F / E attack the selected enemy, a click only selects,
the `confirm` action, the melee direction prompt and `TargetLabel` are removed.

## Input actions

| Action | Keys | Repeat when held | Meaning |
| --- | --- | --- | --- |
| `move_up` / `move_down` / `move_left` / `move_right` | arrows, WASD (unchanged) | yes | move (the selection is kept) |
| `wait_turn` | Space, period (unchanged) | no | wait (the selection is kept) |
| `restart` | R (unchanged) | no | restart the world; clears the selection, keeps auto-targeting |
| `attack_melee` | F | no | melee attack on the selected enemy; with nothing selected and auto-targeting on, select the nearest enemy next to the player |
| `fire` | E | no | ranged attack on the selected enemy; with nothing selected and auto-targeting on, select the nearest enemy the ranged attack can reach |
| `target_next` | Tab | no | select the next enemy of the current map (nearest first, wraps) |
| `cancel` | Escape | no | clear the selection |
| `toggle_auto_target` | T | no | turn auto-targeting on or off (the selection is kept) |
| mouse left button | | no | select the clicked enemy; on an empty cell, a wall or outside the map clear the selection; never attacks |

`confirm` (Enter) is removed from `project.godot` and `TurnInput`. `TurnInput` keeps one pending action per frame and
the held-move repeat (moves only). Every action goes through `Targeting.handle(action, world_engine.enemy_ids)`;
`WorldDemo` applies the returned command to `WorldEngine` (`move` → `try_move`, `wait` → `wait`, `attack` →
`attack(attack_id, enemy_cell(enemy))`, `restart` → `reset`). A left click is converted with
`MapView.cell_at(local position)` (`Vector2i(-1, -1)` outside the map) and `WorldEngine.enemy_at(cell)`, and passed to
`Targeting.click`; it is applied in `_process` only when no key action came in the same frame. After every
`state_changed`, `WorldDemo` calls `Targeting.clear()` when the current map changed, otherwise
`Targeting.keep_only(world_engine.enemy_ids())`.

`WorldDemo.handle_action(action) -> bool` keeps its name and returns whether the game state changed (a selection
change alone returns false). `WorldDemo.handle_click(cell) -> bool` is the testable click path; it always returns
false (a click never changes the game state).

## HUD

| Element | Text | Shown |
| --- | --- | --- |
| turn counter, map name, key help | unchanged | always |
| health | `tr("ui.hud.health").format({"health": h, "max": m})` | with combat |
| combat line | the outcomes of the last turn joined by two spaces; empty when there were none | with combat |
| defeat | `tr("combat.log.player_defeated")` as the combat line while defeated | while defeated |
| attack key | `tr("ui.hud.attack_key").format({"key": key_of(&"attack_melee")})` | with combat, always |
| auto-targeting key and state | `tr("ui.hud.auto_target").format({"key": key_of(&"toggle_auto_target"), "state": tr("ui.hud.on" if on else "ui.hud.off")})` | with combat, always; updated on toggle |
| combat key help | `tr("ui.demo.combat_keys")` | with combat |

`key_of(action)`: the display name of the first key event bound to the action in the `InputMap`
(`InputEventKey.as_text_physical_keycode()`), for example `F` and `T`; empty when unbound. Read when the HUD is
updated, so a rebinding (Spec 014) needs no text change.

Outcome text: `combat.log.too_far` (`{target}`) for `reach` `TOO_FAR`, `combat.log.blocked` (`{target}`) for
`BLOCKED`, otherwise `combat.log.hit` (`{attacker}`, `{target}`, `{damage}`) or `combat.log.miss` (`{attacker}`,
`{target}`), followed by `combat.log.defeated` (`{target}`) when the target was defeated. Names: `tr(name_key)` of the
player or the enemy kind.

`MapView`: enemies drawn in the color of their kind (an exported `Array[Color]`, index = kind; the existing
`enemy_color` when the array is shorter); the cell of the selected enemy drawn as a yellow outline (`marked`, a
public read-only field: `marked` is always the cell of the selection, the name is kept from the first version); `cell_at(position) -> Vector2i`.
`show_state(layout, state, kinds := [], marked_cell := Vector2i(-1, -1))`.

## New translation keys

| Key | `en` |
| --- | --- |
| `ui.hud.health` | `HP: {health}/{max}` |
| `ui.hud.attack_key` | `Melee [{key}]` |
| `ui.hud.auto_target` | `Auto-target [{key}]: {state}` |
| `ui.hud.on` | `on` |
| `ui.hud.off` | `off` |
| `ui.demo.combat_keys` | `Click/Tab: select   F: melee   E: shoot   Esc: deselect   T: auto-target` (changed 2026-12-14) |
| `combat.log.hit` | `{attacker} hit {target} for {damage} damage.` |
| `combat.log.miss` | `{attacker} missed {target}.` |
| `combat.log.defeated` | `{target} is defeated.` |
| `combat.log.too_far` | `{target} is too far away.` (new 2026-12-14) |
| `combat.log.blocked` | `A wall blocks the attack on {target}.` (new 2026-12-14) |
| `combat.log.player_defeated` | `You are defeated. Press R to restart.` |
| `combat.name.player` | `You` |
| `enemy.demo.raider.name` | `Raider` |
| `enemy.demo.brute.name` | `Brute` |

Removed on 2026-12-14: `ui.hud.melee_direction` (no melee direction any more). The `zh_TW` text of the two new keys
and of the changed `ui.demo.combat_keys` was confirmed by the owner on 2026-12-14 and is recorded in
`translations/drafts/spec-003-combat.md` ("Change of 2026-12-14"); T039 writes it into `translations/strings.csv`.

The `zh_TW` text of the other keys was confirmed by the owner on 2026-12-13 and is recorded in
`translations/drafts/spec-003-combat.md`; T001 writes it into `translations/strings.csv`, with names as in
`translations/glossary.md` ("HP" kept in Latin letters; `Brute` is not a literal translation, owner decisions). The
rows are recorded in `assets/AI_CONTENT.md`. Kind names are demo placeholders like the map names (ids and keys stay
stable; renaming is a CSV change).

## Demo data

`data/combat/demo_combat.tres` with the values of [research.md](../research.md) R11; the demo world references it.
The four maps keep their walls and openings; enemies: two or three per map (raider `E`, one brute `B` on two maps),
none within 6 cells (Manhattan) of the player start.
