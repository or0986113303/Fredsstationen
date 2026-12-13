# Contract: Input Actions and HUD

## Input actions (`project.godot`, `[input]`)

| Action | Keys | Engine call |
| --- | --- | --- |
| `move_up` | Up arrow, W | `try_move(Vector2i.UP)` |
| `move_down` | Down arrow, S | `try_move(Vector2i.DOWN)` |
| `move_left` | Left arrow, A | `try_move(Vector2i.LEFT)` |
| `move_right` | Right arrow, D | `try_move(Vector2i.RIGHT)` |
| `wait_turn` | Space, period | `wait()` |
| `restart` | R | `reset()` |

Keys are physical keys (`physical_keycode`), so W A S D sit in the same place on other keyboard layouts. At most one
action is applied per frame. A held move action repeats after `repeat_delay` (0.25 s) every `repeat_interval`
(0.12 s); `wait_turn` and `restart` do not repeat.

`GridDemo.handle_action(action: StringName) -> bool` applies one action and returns whether the state changed; the
scene test calls it directly (GdUnit4 headless does not deliver `InputEvent`s).

Input path (testable without a window):

- `_unhandled_input(event)` ignores echo events; a pressed action of the table is stored as the pending action
  (the first one in a frame wins; later ones in the same frame are dropped).
- `_process(delta)` applies at most one action per frame: the pending action if there is one; otherwise, while a
  move action is still held (`Input.is_action_pressed`), it counts `delta` and repeats that move once after
  `repeat_delay`, then once every `repeat_interval`. Releasing the key resets the timer.
- Scene tests drive this path by calling `_unhandled_input` with `InputEventAction` events, `Input.action_press` /
  `Input.action_release`, and `_process(delta)` with chosen time steps.

## HUD

| Element | Text | Updated |
| --- | --- | --- |
| turn counter | `tr("ui.hud.turn").format({"turn": state.turn})` | on `state_changed` and on start |
| key help | `tr("ui.demo.keys")` | on start |
| map error (only when the map is invalid) | `tr("ui.demo.map_error")`, the parser's messages in the log | on start |
