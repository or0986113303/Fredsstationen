# Contract: Core Interface (world)

The public interface added or changed in `scripts/core/` by this feature. No method takes or returns a `Node`.
Unchanged Spec 001 interface: [turn-engine.md](../../001-grid-turn-movement/contracts/turn-engine.md).

```gdscript
# Changed (default arguments keep Spec 001 calls valid)
class_name MapLayoutParser
static func parse(rows: PackedStringArray, require_player: bool = true) -> MapLayoutParseResult

class_name MapLayout extends RefCounted
var has_player_start: bool          # new; _init(..., has_player: bool = true)

class_name EnemyStep
static func step_toward(layout: MapLayout, from: Vector2i, target: Vector2i,
		blocked: Array[Vector2i]) -> Vector2i            # new
static func choose(layout: MapLayout, state: GameState, index: int) -> Vector2i   # unchanged behavior

# New: data definitions
class_name WorldResource extends Resource
@export var pursuit_distance: int = 6
@export var maps: Array[WorldMapResource] = []

class_name WorldMapResource extends Resource
@export var id: StringName
@export var name_key: String
@export var grid_cell: Vector2i
@export var layout: MapLayoutResource

# New: static world
class_name WorldParser
static func parse(resource: WorldResource) -> WorldParseResult

class_name WorldParseResult extends RefCounted
var world: World                    # null when errors is not empty
var errors: PackedStringArray
var warnings: PackedStringArray

class_name WorldMap extends RefCounted
var id: StringName
var name_key: String
var grid_cell: Vector2i
var layout: MapLayout

class_name World extends RefCounted
var maps: Array[WorldMap]
var map_size: Vector2i
var pursuit_distance: int
var start_map: int
func neighbor(map_index: int, direction: Vector2i) -> int        # -1 when none
func entry_cell(cell: Vector2i, direction: Vector2i) -> Vector2i
func distance_to_edge(cell: Vector2i, direction: Vector2i) -> int
func is_edge(cell: Vector2i) -> bool
func home_inward(map_index: int, arrival: Vector2i, direction: Vector2i) -> Vector2i
func arrival_cell(map_index: int, facing: Vector2i, direction: Vector2i,
		taken: Array[Vector2i]) -> Vector2i                         # (-1, -1) when none

# New: runtime state
class_name MapState extends RefCounted
var enemies: Array[Vector2i]
var homes: Array[Vector2i]

class_name Pursuer extends RefCounted
var target_map: int
var cell: Vector2i
var due_turn: int
var order: int
var direction: Vector2i

class_name WorldState extends RefCounted
var current_map: int
var player: Vector2i
var turn: int
var maps: Array[MapState]
var transit: Array[Pursuer]
var next_order: int
static func initial(world: World) -> WorldState
func current_view() -> GameState
func enemy_count() -> int
func duplicate_state() -> WorldState
func equals(other: WorldState) -> bool

# New: engine
class_name WorldEngine extends RefCounted
signal state_changed
var world: World                    # read-only
var state: WorldState               # read-only for callers
func _init(the_world: World) -> void
func try_move(direction: Vector2i) -> bool   # false: refused, nothing changed, no signal
func wait() -> void
func reset() -> void
```

Behavior: [data-model.md](../data-model.md) "WorldEngine turn". `state_changed` is emitted once per accepted turn
and on `reset()`, after the whole world is updated.
