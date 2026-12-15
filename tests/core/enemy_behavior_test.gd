extends GdUnitTestSuite
## EnemyBehavior: the built-in behavior, initiative, wandering and flee-mindedness
## (specs/006-enemy-ai/data-model.md "EnemyBehavior", research.md R9).

const HIGH := EnemyBehavior.Initiative.HIGH
const MEDIUM := EnemyBehavior.Initiative.MEDIUM
const LOW := EnemyBehavior.Initiative.LOW
const NEVER := EnemyBehavior.Flee.NEVER
const WOUNDED := EnemyBehavior.Flee.WOUNDED
const ON_SIGHT := EnemyBehavior.Flee.ON_SIGHT


## One kind per entry of initiatives, flees and thresholds.
func _behavior(
	initiatives: Array[int], flees: Array[int], thresholds: Array[int], radius: int
) -> EnemyBehavior:
	var behavior := EnemyBehavior.builtin(initiatives.size())
	behavior.initiative = initiatives
	behavior.flee = flees
	behavior.threshold = thresholds
	behavior.wander_radius = radius
	return behavior


func test_the_builtin_behavior_is_high_never_and_still() -> void:
	var behavior := EnemyBehavior.builtin(2)
	assert_array(behavior.initiative).is_equal([HIGH, HIGH])
	assert_array(behavior.flee).is_equal([NEVER, NEVER])
	assert_array(behavior.threshold).is_equal([0, 0])
	assert_int(behavior.wander_radius).is_equal(0)
	assert_int(behavior.pause_min).is_equal(0)
	assert_int(behavior.pause_max).is_equal(0)
	assert_int(behavior.rng_seed).is_equal(0)
	assert_bool(behavior.wanders(0)).is_false()
	assert_bool(behavior.starts_hostile(1)).is_true()


func test_only_high_initiative_starts_hostile() -> void:
	var behavior := _behavior([HIGH, MEDIUM, LOW], [NEVER, NEVER, NEVER], [0, 0, 0], 3)
	assert_bool(behavior.starts_hostile(0)).is_true()
	assert_bool(behavior.starts_hostile(1)).is_false()
	assert_bool(behavior.starts_hostile(2)).is_false()


func test_high_and_medium_wander_when_the_radius_is_above_zero() -> void:
	var behavior := _behavior([HIGH, MEDIUM, LOW], [NEVER, NEVER, NEVER], [0, 0, 0], 3)
	assert_bool(behavior.wanders(0)).is_true()
	assert_bool(behavior.wanders(1)).is_true()
	assert_bool(behavior.wanders(2)).is_false()
	behavior.wander_radius = 0
	assert_bool(behavior.wanders(0)).is_false()
	assert_bool(behavior.wanders(1)).is_false()


func test_flee_mindedness_per_rule() -> void:
	var behavior := _behavior([HIGH, HIGH, HIGH], [NEVER, WOUNDED, ON_SIGHT], [0, 40, 0], 0)
	assert_bool(behavior.flee_minded(0, 1, 6)).is_false()
	assert_bool(behavior.flee_minded(1, 6, 6)).is_false()
	assert_bool(behavior.flee_minded(1, 2, 6)).is_true()
	assert_bool(behavior.flee_minded(1, 3, 6)).is_false()
	assert_bool(behavior.flee_minded(2, 6, 6)).is_true()


func test_the_threshold_is_compared_without_rounding() -> void:
	var behavior := _behavior([HIGH], [WOUNDED], [50], 0)
	assert_bool(behavior.flee_minded(0, 3, 7)).is_true()
	assert_bool(behavior.flee_minded(0, 4, 7)).is_false()


func test_without_combat_only_on_sight_flees() -> void:
	var behavior := _behavior([HIGH, HIGH, HIGH], [NEVER, WOUNDED, ON_SIGHT], [0, 99, 0], 0)
	assert_bool(behavior.flee_minded(0, 0, 0)).is_false()
	assert_bool(behavior.flee_minded(1, 0, 0)).is_false()
	assert_bool(behavior.flee_minded(2, 0, 0)).is_true()


func test_kinds_beyond_the_lists_use_the_builtin_values() -> void:
	var behavior := EnemyBehavior.builtin(1)
	assert_bool(behavior.starts_hostile(3)).is_true()
	assert_bool(behavior.flee_minded(3, 1, 6)).is_false()
	assert_bool(behavior.wanders(3)).is_false()
