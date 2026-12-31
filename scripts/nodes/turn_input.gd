class_name TurnInput
extends RefCounted
## The input path shared by the demos: at most one action per frame, echo events ignored, a held
## move repeated at a steady pace. Contract: specs/002-linked-maps/contracts/input-and-hud.md
## (first defined by specs/001-grid-turn-movement/contracts/input-and-hud.md).

const MOVE_ACTIONS: Array[StringName] = [&"move_up", &"move_down", &"move_left", &"move_right"]
## The combat actions (Spec 003), the number keys and the catalog key (Spec 007) never repeat when
## held.
const ACTIONS: Array[StringName] = [
	&"move_up",
	&"move_down",
	&"move_left",
	&"move_right",
	&"wait_turn",
	&"restart",
	&"attack_melee",
	&"fire",
	&"target_next",
	&"cancel",
	&"toggle_auto_target",
	&"skill_1",
	&"skill_2",
	&"skill_3",
	&"skill_4",
	&"skill_5",
	&"skill_6",
	&"skill_7",
	&"skill_8",
	&"skill_9",
	&"toggle_catalog",
	&"toggle_inventory",
	&"toggle_pickup",
	&"toggle_gear",
	&"ui_accept",
]
const NO_ACTION := &""

## Seconds a move key is held before it repeats.
var repeat_delay: float = 0.25
## Seconds between repeats while the key stays held.
var repeat_interval: float = 0.12

var _pending: StringName = NO_ACTION
var _held: StringName = NO_ACTION
var _held_time: float = 0.0
var _next_repeat: float = 0.0


## Stores the first pressed action of ACTIONS in a frame; ignores echo events. Returns true when
## the event was one of the actions (the caller marks it handled).
func on_input(event: InputEvent) -> bool:
	if event.is_echo():
		return false
	for action in ACTIONS:
		if event.is_action_pressed(action):
			if _pending == NO_ACTION:
				_pending = action
			return true
	return false


## Forgets the pending action and the held move, so a key held now does not repeat (Spec 007: the
## catalog screen opens).
func stop() -> void:
	_pending = NO_ACTION
	_held = NO_ACTION


## The action to apply in this frame, or NO_ACTION: the pending action if there is one,
## otherwise a repeat of the held move once its time has come.
func next_action(delta: float) -> StringName:
	if _pending != NO_ACTION:
		var action := _pending
		_pending = NO_ACTION
		_held = action if MOVE_ACTIONS.has(action) else NO_ACTION
		_held_time = 0.0
		_next_repeat = repeat_delay
		return action
	if _held == NO_ACTION:
		return NO_ACTION
	if not Input.is_action_pressed(_held):
		_held = NO_ACTION
		return NO_ACTION
	_held_time += delta
	if _held_time >= _next_repeat:
		_next_repeat += repeat_interval
		return _held
	return NO_ACTION
