# Contract: Input and HUD of the World Demo

## Input

Unchanged from Spec 001 ([input-and-hud.md](../../001-grid-turn-movement/contracts/input-and-hud.md)): the same six
actions, keys, one action per frame and held-move repeat. A held move that crosses an edge keeps repeating on the new
map (each repeat is one turn and at most one crossing).

The input path moves into `TurnInput` (`scripts/nodes/turn_input.gd`, `RefCounted`), shared by `GridDemo` and
`WorldDemo`:

```gdscript
class_name TurnInput extends RefCounted
const NO_ACTION := &""
var repeat_delay: float = 0.25
var repeat_interval: float = 0.12
## Stores the first pressed action of ACTIONS in a frame; ignores echo events. Returns true
## when the event was one of the actions (the caller marks it handled).
func on_input(event: InputEvent) -> bool
## The action to apply in this frame, or NO_ACTION: the pending action, or a held move repeat.
func next_action(delta: float) -> StringName
```

`GridDemo` and `WorldDemo` keep their exported `repeat_delay` / `repeat_interval` and their `handle_action(action)`;
their `_unhandled_input` and `_process` delegate to `TurnInput`. The Spec 001 scene tests stay unchanged and must pass.

`WorldDemo.handle_action(action: StringName) -> bool` maps actions to `WorldEngine` as `GridDemo` does to
`TurnEngine`.

## HUD

| Element | Text | Updated |
| --- | --- | --- |
| turn counter | `tr("ui.hud.turn").format({"turn": state.turn})` (existing key) | on `state_changed` and on start |
| map name | `tr(world.maps[state.current_map].name_key)` | on `state_changed` and on start |
| key help | `tr("ui.demo.keys")` (existing key) | on start |
| world error (only when the world is invalid) | `tr("ui.demo.map_error")` (existing key); every error logged with `push_error("World data: ...")`, every warning with `push_warning` | on start |

## New translation keys

| Key | `en` |
| --- | --- |
| `map.demo.station.name` | Station |
| `map.demo.woods.name` | Woods |
| `map.demo.marsh.name` | Marsh |
| `map.demo.ruins.name` | Ruins |

The `zh_TW` text is proposed to the owner and written only in `translations/strings.csv`; the rows are recorded in
`assets/AI_CONTENT.md` like the Spec 001 keys.

These names are placeholders for the demo (owner, 2026-12-13): a later world will rename and extend the maps (for
example a village, or numbered parts of a forest). Map ids and name keys stay stable once chosen; renaming a map means
changing its CSV text only, and adding maps means new map files, a world entry and a CSV row, with no code change.

## Demo world

2 x 2 maps of 24 x 14 cells: `station` (0, 0, holds `@`), `woods` (1, 0), `marsh` (0, 1), `ruins` (1, 1); every
shared edge has at least two openings; each map holds three or four enemies, some placed within 6 cells of an
opening so pursuit is seen early.
