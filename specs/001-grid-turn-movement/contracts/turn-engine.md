# Contract: Core Interface

The public interface of the `scripts/core/` classes that the presentation and later specs use. No method takes or
returns a `Node`. Types are GDScript static types.

```gdscript
class_name MapLayoutParser
static func parse(rows: PackedStringArray) -> MapLayoutParseResult

class_name MapLayoutParseResult extends RefCounted
var layout: MapLayout          # null when errors is not empty
var errors: PackedStringArray

class_name MapLayout extends RefCounted
var width: int
var height: int
var player_start: Vector2i
var enemy_starts: Array[Vector2i]   # turn order
func in_bounds(cell: Vector2i) -> bool
func is_wall(cell: Vector2i) -> bool    # true outside the map
func is_floor(cell: Vector2i) -> bool

class_name GameState extends RefCounted
var player: Vector2i
var enemies: Array[Vector2i]
var turn: int
static func initial(layout: MapLayout) -> GameState
func is_occupied(cell: Vector2i) -> bool
func duplicate_state() -> GameState
func equals(other: GameState) -> bool

class_name EnemyStep
static func choose(layout: MapLayout, state: GameState, index: int) -> Vector2i

class_name TurnEngine extends RefCounted
signal state_changed
var layout: MapLayout           # read-only
var state: GameState            # read-only for callers
func _init(map_layout: MapLayout) -> void
func try_move(direction: Vector2i) -> bool   # false: refused, nothing changed, no signal
func wait() -> void
func reset() -> void
```

Behavior: [data-model.md](../data-model.md) "TurnEngine" and "EnemyStep". `state_changed` is emitted after the
state is complete (player, every enemy and the counter updated), never in between.
