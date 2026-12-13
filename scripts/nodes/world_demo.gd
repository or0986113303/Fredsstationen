class_name WorldDemo
extends Node2D
## The joined maps demo: loads the world, owns the WorldEngine, turns input actions into engine
## calls and shows the HUD (turn and map name). Contract:
## specs/002-linked-maps/contracts/input-and-hud.md.

const MOVES := {
	&"move_up": Vector2i.UP,
	&"move_down": Vector2i.DOWN,
	&"move_left": Vector2i.LEFT,
	&"move_right": Vector2i.RIGHT,
}

@export var world: WorldResource
## Seconds a move key is held before it repeats.
@export var repeat_delay: float = 0.25
## Seconds between repeats while the key stays held.
@export var repeat_interval: float = 0.12

## Null when the world is invalid.
var world_engine: WorldEngine

var _input := TurnInput.new()

@onready var _map_view: MapView = $MapView
@onready var _turn_label: Label = $Hud/TurnLabel
@onready var _map_label: Label = $Hud/MapLabel
@onready var _error_label: Label = $Hud/ErrorLabel


func _ready() -> void:
	var result := WorldParser.parse(world if world != null else WorldResource.new())
	for message in result.warnings:
		push_warning("World data: %s" % message)
	if not result.errors.is_empty():
		for message in result.errors:
			push_error("World data: %s" % message)
		_error_label.visible = true
		_map_view.visible = false
		_turn_label.visible = false
		_map_label.visible = false
		return
	world_engine = WorldEngine.new(result.world)
	world_engine.state_changed.connect(_on_state_changed)
	_on_state_changed()
	_center_map()


## Applies one action at once; returns whether the game state changed.
func handle_action(action: StringName) -> bool:
	if world_engine == null:
		return false
	if MOVES.has(action):
		return world_engine.try_move(MOVES[action])
	if action == &"wait_turn":
		world_engine.wait()
		return true
	if action == &"restart":
		world_engine.reset()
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
	var state := world_engine.state
	var current := world_engine.world.maps[state.current_map]
	_map_view.show_state(current.layout, state.current_view())
	_turn_label.text = tr("ui.hud.turn").format({"turn": state.turn})
	_map_label.text = tr(current.name_key)


## Every map has the same size, so the map is centered once.
func _center_map() -> void:
	var view_size := get_viewport_rect().size
	_map_view.position = ((view_size - _map_view.map_size()) / 2.0).floor()
