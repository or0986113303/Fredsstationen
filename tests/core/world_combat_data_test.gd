extends GdUnitTestSuite
## Every documented combat value, changed in the resources, reaches the rules with no code change
## (User Story 3; SC-002; specs/003-turn-based-combat/data-model.md "CombatResource",
## "CombatantResource", "AttackResource").

const F := preload("res://tests/core/world_fixtures.gd")
const C := preload("res://tests/core/combat_fixtures.gd")
## The player with a raider (id 0) on its right, the cell NEIGHBOR.
const SIDE_BY_SIDE: Array[String] = ["@E...", ".....", "....."]
## The player and a raider seven cells apart on an open row.
const FAR: Array[String] = ["@......E", "........", "........"]
const BRUTE_SIDE: Array[String] = ["@B...", ".....", "....."]
const NEIGHBOR := Vector2i(1, 0)
const ROLLS := 12


func _engine(resource: CombatResource, rows: Array[String] = SIDE_BY_SIDE) -> WorldEngine:
	return C.engine([F.map(&"a", Vector2i(0, 0), rows)], resource)


static func _raider(resource: CombatResource) -> CombatantResource:
	return resource.enemy_kinds[0]


static func _melee(resource: CombatResource) -> AttackResource:
	return Combat.attack_of(resource.player, &"melee")


## The player's melee on the raider of SIDE_BY_SIDE; returns the damage dealt.
func _melee_damage(resource: CombatResource) -> int:
	var engine := _engine(resource)
	assert_bool(engine.attack(&"melee", NEIGHBOR)).is_true()
	var first := engine.state.outcomes[0]
	assert_int(first.attacker).is_equal(AttackOutcome.PLAYER)
	return first.damage


## The hit chance of the player's melee on the raider, as the engine's rules compute it.
func _melee_chance(resource: CombatResource) -> int:
	var combat := _engine(resource).world.combat
	return combat.hit_chance(_melee(resource), combat.enemy_kinds[0])


## The hit and damage of ROLLS player melee attacks on a brute (BRUTE_SIDE); both have a lot of
## health, so no attack is refused.
func _roll_sequence(rng_seed: int) -> Array:
	var resource := C.combat()
	resource.rng_seed = rng_seed
	resource.enemy_kinds[1].max_health = 1000
	resource.player.max_health = 1000
	var engine := _engine(resource, BRUTE_SIDE)
	var rolls: Array = []
	for count in ROLLS:
		engine.attack(&"melee", NEIGHBOR)
		rolls.append([engine.state.outcomes[0].hit, engine.state.outcomes[0].damage])
	return rolls


func test_an_enemy_kind_max_health_is_its_starting_health() -> void:
	var resource := C.combat()
	_raider(resource).max_health = 9
	assert_int(_engine(resource).state.maps[0].health[0]).is_equal(9)


func test_the_player_max_health_is_the_starting_health() -> void:
	var resource := C.combat()
	resource.player.max_health = 35
	assert_int(_engine(resource).state.player_health).is_equal(35)


func test_defense_lowers_the_damage_taken() -> void:
	var resource := C.fixed(100, 5, 1)
	assert_int(_melee_damage(resource)).is_equal(5)
	_raider(resource).defense = 2
	assert_int(_melee_damage(resource)).is_equal(3)


func test_equal_damage_bounds_give_that_damage() -> void:
	var resource := C.fixed(100, 1, 1)
	_melee(resource).damage_min = 4
	_melee(resource).damage_max = 4
	assert_int(_melee_damage(resource)).is_equal(4)


func test_evasion_lowers_the_hit_chance() -> void:
	var resource := C.combat()
	assert_int(_melee_chance(resource)).is_equal(70)
	_raider(resource).evasion = 30
	assert_int(_melee_chance(resource)).is_equal(50)


func test_accuracy_sets_the_hit_chance() -> void:
	var resource := C.combat()
	_melee(resource).accuracy = 60
	assert_int(_melee_chance(resource)).is_equal(50)


func test_the_hit_chance_bounds_clamp_the_hit_chance() -> void:
	var resource := C.combat()
	resource.hit_chance_max = 60
	assert_int(_melee_chance(resource)).is_equal(60)
	resource.hit_chance_max = 95
	resource.hit_chance_min = 75
	assert_int(_melee_chance(resource)).is_equal(75)


func test_a_forced_miss_comes_from_the_hit_chance_bounds() -> void:
	var resource := C.fixed(0, 3, 1)
	var engine := _engine(resource)
	engine.attack(&"melee", NEIGHBOR)
	assert_bool(engine.state.outcomes[0].hit).is_false()
	assert_int(engine.state.maps[0].health[0]).is_equal(6)


func test_max_range_makes_a_further_enemy_reachable() -> void:
	var resource := C.combat()
	var ranged := Combat.attack_of(resource.player, &"ranged")
	assert_array(_engine(resource, FAR).enemy_ids(&"ranged")).is_empty()
	ranged.max_range = 7
	var ids := _engine(resource, FAR).enemy_ids(&"ranged")
	assert_int(ids.size()).is_equal(1)
	assert_int(ids[0]).is_equal(0)


func test_a_different_seed_gives_a_different_roll_sequence() -> void:
	var first := _roll_sequence(20261213)
	assert_that(_roll_sequence(20261213)).is_equal(first)
	assert_that(_roll_sequence(42)).is_not_equal(first)
