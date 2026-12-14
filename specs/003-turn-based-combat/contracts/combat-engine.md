# Contract: Combat Engine Interface

Additions to [Spec 002 contracts/world-engine.md](../../002-linked-maps/contracts/world-engine.md). Behavior:
[data-model.md](../data-model.md).

```gdscript
class_name WorldEngine extends RefCounted
## Uses the player's attack attack_id on the enemy at target on the current map and runs the
## turn. Returns false, with nothing changed and no signal, when there is no combat, the player
## is defeated, the attack does not exist or target holds no enemy. An enemy out of range or
## (range > 1) behind a wall is attacked in vain: the turn runs with one outcome TOO_FAR or
## BLOCKED and no roll (revised 2026-12-14, research.md R14).
func attack(attack_id: StringName, target: Vector2i) -> bool
## Cells of the enemies attack_id can reach on the current map, nearest first (distance, row,
## column).
func targets(attack_id: StringName) -> Array[Vector2i]
## Ids of the current map's enemies in the same order; with an attack id only those it can reach.
func enemy_ids(attack_id: StringName = &"") -> Array[int]
## Id of the current map's enemy on cell, or -1.
func enemy_at(cell: Vector2i) -> int
## Cell of the current map's enemy with id, or NO_CELL.
func enemy_cell(id: int) -> Vector2i
## try_move, wait: refused while state.is_defeated(); reset: always allowed.
```

```gdscript
class_name Combat extends RefCounted
var rng_seed: int
var hit_chance_min: int
var hit_chance_max: int
var player: CombatantResource
var enemy_kinds: Array[CombatantResource]
func kind_of_glyph(glyph: String) -> int
func attack_of(combatant: CombatantResource, id: StringName) -> AttackResource
func hit_chance(attack: AttackResource, target: CombatantResource) -> int
## {"hit": bool, "damage": int}; one or two rolls on rng, in that order.
func resolve(attack: AttackResource, target: CombatantResource, rng: RandomNumberGenerator) -> Dictionary
static func in_range(from: Vector2i, to: Vector2i, attack_range: int) -> bool
static func line_clear(layout: MapLayout, from: Vector2i, to: Vector2i) -> bool
```

```gdscript
class_name CombatParser extends RefCounted
static func parse(resource: CombatResource) -> CombatParseResult
```

```gdscript
class_name Targeting extends RefCounted
## Revised 2026-12-14 (research.md R13): one selection, no modes.
const NONE := -1
var selected: int
var auto_targeting: bool
## Command: {"kind": StringName, "direction": Vector2i, "attack_id": StringName, "enemy": int}
## ranked.call(attack_id) returns WorldEngine.enemy_ids(attack_id).
func handle(action: StringName, ranked: Callable) -> Dictionary
func click(enemy_id: int) -> void
func keep_only(ids: Array[int]) -> void
func clear() -> void
```

Changed signatures (defaults keep every existing call):

```gdscript
MapLayoutParser.parse(rows, require_player := true, enemy_glyphs := "E") -> MapLayoutParseResult
MapState.add(cell, home, kind := 0, health := 0, id := -1) -> void
Pursuer.new(map_index, arrival, due, number, crossing, kind := 0, health := 0, id := -1)
AttackOutcome.new(attacker, target, attack_id, hit, damage, defeated, reach := AttackOutcome.Reach.REACHED)
```

Guarantees:
- `attack` and the turn after it emit `state_changed` exactly once; `state.outcomes` then holds the turn's attacks.
- With the same world and the same calls after `reset()`, every outcome and the final `state` are equal.
- A world without combat data behaves exactly as in Spec 002 (`attack` always false, `targets` and `enemy_ids`
  always empty; enemies still get ids).
- An enemy keeps its id while it moves, pursues and arrives; ids are unique over the world and rebuilt equal by
  `reset()`.
