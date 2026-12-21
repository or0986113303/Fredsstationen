extends RefCounted
## Records play in the shipped demo world for the SC-001 replay (not a test suite;
## specs/007-data-layer/research.md R12). A seeded policy chooses 240 actions; each action and the
## values after it are kept. The attack ids of outcomes are left out on purpose (R6).
## tests/data/recordings/demo_before_catalog.json was saved with save() before Spec 007 changed
## any data or rule, and is never recorded again.

const DEMO_WORLD := "res://data/world/demo_world.tres"
const RECORDING := "res://tests/data/recordings/demo_before_catalog.json"
const ACTIONS := 240
const RUN_SEED := 20261221
const MOVES: Array[Vector2i] = [Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT, Vector2i.UP]


## A fresh engine on the shipped demo world, or null when the world does not parse.
static func engine() -> WorldEngine:
	var resource := load(DEMO_WORLD) as WorldResource
	if resource == null:
		return null
	var parsed := WorldParser.parse(resource)
	if not parsed.errors.is_empty():
		return null
	return WorldEngine.new(parsed.world)


## Plays ACTIONS seeded actions; returns {"start": snapshot, "actions": [...], "turns": [...]},
## one entry of turns per action.
static func record() -> Dictionary:
	var played := engine()
	var rng := RandomNumberGenerator.new()
	rng.seed = RUN_SEED
	var heading := 0
	var actions: Array = []
	var turns: Array = []
	var start := snapshot(played, true)
	for _step in ACTIONS:
		var action := _choose(played, rng, heading)
		var accepted := perform(played, action)
		if action.do == "move" and not accepted:
			# A refused move turns the heading once and tries that direction instead.
			heading = (heading + 1) % MOVES.size()
			action = _move(MOVES[heading])
			accepted = perform(played, action)
		if action.do == "move" and rng.randi_range(0, 7) == 0:
			heading = rng.randi_range(0, MOVES.size() - 1)
		actions.append(action)
		turns.append(snapshot(played, accepted))
	return {"start": start, "actions": actions, "turns": turns}


## Replays actions on a fresh engine; returns {"start": snapshot, "turns": [...]}.
static func replay(actions: Array) -> Dictionary:
	var played := engine()
	var start := snapshot(played, true)
	var turns: Array = []
	for action: Dictionary in actions:
		var accepted := perform(played, action)
		turns.append(snapshot(played, accepted))
	return {"start": start, "turns": turns}


## Reads the saved recording; an empty dictionary when it is missing or broken.
static func load_recording() -> Dictionary:
	var text := FileAccess.get_file_as_string(RECORDING)
	var data: Variant = JSON.parse_string(text)
	return data if data is Dictionary else {}


## Writes a new recording to path (used once, before Spec 007 changed anything).
static func save(path: String = RECORDING) -> Error:
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return FileAccess.get_open_error()
	file.store_string(_lines(record()))
	file.close()
	return OK


## The recording as JSON with one action or turn per line, for readable diffs.
static func _lines(data: Dictionary) -> String:
	var text := '{\n"start": %s,\n"actions": [\n' % JSON.stringify(data.start)
	text += _rows(data.actions) + '],\n"turns": [\n' + _rows(data.turns) + "]\n}\n"
	return text


static func _rows(values: Array) -> String:
	var rows := PackedStringArray()
	for value: Variant in values:
		rows.append(JSON.stringify(value))
	return ",\n".join(rows) + "\n"


## Runs one recorded action; true when the engine accepted it.
static func perform(played: WorldEngine, action: Dictionary) -> bool:
	match action.do:
		"move":
			return played.try_move(Vector2i(int(action.x), int(action.y)))
		"attack":
			return played.attack(StringName(action.slot), Vector2i(int(action.x), int(action.y)))
		"wait":
			return played.wait()
		"restart":
			played.reset()
			return true
	return false


## The recorded values after an action: turn, map, player cell and health, every enemy by id
## (map, cell, health, mode, hostility, whether in transit) and the outcomes without attack ids.
static func snapshot(played: WorldEngine, accepted: bool) -> Dictionary:
	var state := played.state
	var enemies: Array = []
	for map_index in state.maps.size():
		var map_state := state.maps[map_index]
		for index in map_state.enemies.size():
			(
				enemies
				. append(
					{
						"id": map_state.ids[index],
						"map": map_index,
						"cell": [map_state.enemies[index].x, map_state.enemies[index].y],
						"health": map_state.health[index],
						"mode": map_state.modes[index],
						"hostile": map_state.hostile[index],
						"transit": false,
					}
				)
			)
	for pursuer in state.transit:
		(
			enemies
			. append(
				{
					"id": pursuer.id,
					"map": pursuer.target_map,
					"cell": [pursuer.cell.x, pursuer.cell.y],
					"health": pursuer.health,
					"mode": pursuer.mode,
					"hostile": pursuer.hostile,
					"transit": true,
				}
			)
		)
	enemies.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.id < b.id)
	var outcomes: Array = []
	for outcome in state.outcomes:
		(
			outcomes
			. append(
				{
					"attacker": outcome.attacker,
					"target": outcome.target,
					"hit": outcome.hit,
					"damage": outcome.damage,
					"defeated": outcome.defeated,
					"reach": outcome.reach,
				}
			)
		)
	return {
		"accepted": accepted,
		"turn": state.turn,
		"map": state.current_map,
		"player": [state.player.x, state.player.y],
		"health": state.player_health,
		"enemies": enemies,
		"outcomes": outcomes,
	}


## The seeded policy: restart when defeated; otherwise mostly attack a reachable visible enemy
## (melee when next to one), approach a visible enemy, or walk along the heading; sometimes wait.
static func _choose(played: WorldEngine, rng: RandomNumberGenerator, heading: int) -> Dictionary:
	if played.state.is_defeated():
		return {"do": "restart"}
	var roll := rng.randi_range(0, 9)
	var melee := played.targets(&"melee")
	var ranged := played.targets(&"ranged")
	var visible := played.enemy_ids()
	if roll < 7 and not melee.is_empty():
		return _attack(&"melee", melee[0])
	if roll < 6 and not ranged.is_empty():
		return _attack(&"ranged", ranged[0])
	if roll == 9:
		return {"do": "wait"}
	if roll < 8 and not visible.is_empty():
		var goal := played.enemy_cell(visible[0])
		var step := goal - played.state.player
		if absi(step.x) >= absi(step.y) and step.x != 0:
			return _move(Vector2i(signi(step.x), 0))
		if step.y != 0:
			return _move(Vector2i(0, signi(step.y)))
	return _move(MOVES[heading])


static func _attack(slot: StringName, cell: Vector2i) -> Dictionary:
	return {"do": "attack", "slot": String(slot), "x": cell.x, "y": cell.y}


static func _move(direction: Vector2i) -> Dictionary:
	return {"do": "move", "x": direction.x, "y": direction.y}


## value as JSON text the way it reads back from the recording file (whole numbers become
## floats), so that a fresh snapshot and a recorded one compare as equal text.
static func as_text(value: Variant) -> String:
	return JSON.stringify(JSON.parse_string(JSON.stringify(value)))
