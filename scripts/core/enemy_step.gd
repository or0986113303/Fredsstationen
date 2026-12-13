class_name EnemyStep
extends RefCounted
## The enemy step rule: one step toward a target cell when that is possible.
## Rule: specs/001-grid-turn-movement/research.md R3; shared by chasing and walking home:
## specs/002-linked-maps/research.md R5.


## The cell enemy index ends on this turn when it chases the player. Occupied means the player
## or any enemy at this moment, so enemies acting earlier in the turn are seen where they moved to.
static func choose(layout: MapLayout, state: GameState, index: int) -> Vector2i:
	var blocked: Array[Vector2i] = state.enemies.duplicate()
	blocked.append(state.player)
	return step_toward(layout, state.enemies[index], state.player, blocked)


## One step from `from` toward `target` along the axis with the larger distance (horizontal on
## a tie); if that cell is a wall, outside the map or in `blocked`, one step along the other axis
## when its distance is not zero; otherwise `from` itself.
static func step_toward(
	layout: MapLayout, from: Vector2i, target: Vector2i, blocked: Array[Vector2i]
) -> Vector2i:
	var distance := target - from
	var horizontal := Vector2i(signi(distance.x), 0)
	var vertical := Vector2i(0, signi(distance.y))
	var steps: Array[Vector2i] = [horizontal, vertical]
	if absi(distance.y) > absi(distance.x):
		steps = [vertical, horizontal]
	for step in steps:
		if step == Vector2i.ZERO:
			continue
		var cell := from + step
		if layout.is_floor(cell) and not blocked.has(cell):
			return cell
	return from
