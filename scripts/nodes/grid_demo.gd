class_name GridDemo
extends Node2D
## The grid movement demo: loads the map, owns the TurnEngine, turns input actions into
## engine calls and shows the HUD. Input path (shared through TurnInput):
## specs/001-grid-turn-movement/contracts/input-and-hud.md.

const MOVES := {
	&"move_up": Vector2i.UP,
	&"move_down": Vector2i.DOWN,
	&"move_left": Vector2i.LEFT,
	&"move_right": Vector2i.RIGHT,
}

@export var map: MapLayoutResource
## Seconds a move key is held before it repeats.
@export var repeat_delay: float = 0.25
## Seconds between repeats while the key stays held.
@export var repeat_interval: float = 0.12

## Null when the map is invalid.
var turn_engine: TurnEngine

var _input := TurnInput.new()

@onready var _map_view: MapView = $MapView
@onready var _turn_label: Label = $Hud/TurnLabel
@onready var _error_label: Label = $Hud/ErrorLabel


func _ready() -> void:
	var rows := map.rows if map != null else PackedStringArray()
	var result := MapLayoutParser.parse(rows)
	if not result.errors.is_empty():
		for message in result.errors:
			push_error("Map data: %s" % message)
		_error_label.visible = true
		_map_view.visible = false
		_turn_label.visible = false
		return
	turn_engine = TurnEngine.new(result.layout)
	turn_engine.state_changed.connect(_on_state_changed)
	_on_state_changed()
	_center_map()


## Applies one action at once; returns whether the game state changed.
func handle_action(action: StringName) -> bool:
	if turn_engine == null:
		return false
	if MOVES.has(action):
		return turn_engine.try_move(MOVES[action])
	if action == &"wait_turn":
		turn_engine.wait()
		return true
	if action == &"restart":
		turn_engine.reset()
		return true
	return false


func _unhandled_input(event: InputEvent) -> void:
	if _input.on_input(event):
		get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	_input.repeat_delay = repeat_delay
	_input.repeat_interval = repeat_interval
	var action := _input.next_action(delta)
	if action != TurnInput.NO_ACTION:
		handle_action(action)


func _on_state_changed() -> void:
	_map_view.show_state(turn_engine.layout, turn_engine.state)
	_turn_label.text = tr("ui.hud.turn").format({"turn": turn_engine.state.turn})


func _center_map() -> void:
	var view_size := get_viewport_rect().size
	_map_view.position = ((view_size - _map_view.map_size()) / 2.0).floor()
