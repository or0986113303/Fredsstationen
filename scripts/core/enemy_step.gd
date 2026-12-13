class_name EnemyStep
extends RefCounted
## The enemy rule of this stage: step one cell toward the player when that is possible.
## Rule: specs/001-grid-turn-movement/research.md R3.


## The cell enemy index ends on this turn: one step along the axis with the larger distance to
## the player (horizontal on a tie); if that cell is not free floor, one step along the other
## axis when its distance is not zero; otherwise its own cell. Occupied means the player or any
## enemy at this moment, so enemies acting earlier in the turn are seen where they moved to.
static func choose(layout: MapLayout, state: GameState, index: int) -> Vector2i:
	var enemy := state.enemies[index]
	var distance := state.player - enemy
	var horizontal := Vector2i(signi(distance.x), 0)
	var vertical := Vector2i(0, signi(distance.y))
	var steps: Array[Vector2i] = [horizontal, vertical]
	if absi(distance.y) > absi(distance.x):
		steps = [vertical, horizontal]
	for step in steps:
		if step == Vector2i.ZERO:
			continue
		var target := enemy + step
		if layout.is_floor(target) and not state.is_occupied(target):
			return target
	return enemy
