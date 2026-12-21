extends GdUnitTestSuite
## The number keys on the shared selection (specs/007-data-layer/contracts/skill-engine.md
## "Targeting.handle", research.md R9; spec.md FR-008, FR-021): every row of the table, and the
## other actions unchanged.

const F := preload("res://tests/core/world_fixtures.gd")
const C := preload("res://tests/core/combat_fixtures.gd")

const NEAREST := 4

var _asked: Array[StringName] = []
var _numbers: Array[int] = []
var _empty := false
## The answer of the stand-in check: {known, needs_target, refusal}.
var _answer: Dictionary = {}


func before_test() -> void:
	_asked = []
	_numbers = []
	_empty = false
	_answer = _damage()


static func _damage() -> Dictionary:
	return {"known": true, "needs_target": true, "refusal": SkillTurn.Refusal.NONE}


func _ranked(slot: StringName) -> Array[int]:
	_asked.append(slot)
	if _empty:
		return []
	return [NEAREST, 9]


func _check(number: int) -> Dictionary:
	_numbers.append(number)
	return _answer


func _press(targeting: Targeting, action: StringName) -> Dictionary:
	return targeting.handle(action, _ranked, _check)


static func _selected(id: int, auto: bool = false) -> Targeting:
	var targeting := Targeting.new()
	targeting.selected = id
	targeting.auto_targeting = auto
	return targeting


func test_without_a_check_or_an_unknown_number_nothing_happens() -> void:
	var targeting := _selected(3)
	assert_that(targeting.handle(&"skill_2", _ranked).kind).is_equal(&"none")
	_answer = {"known": false, "needs_target": false, "refusal": SkillTurn.Refusal.NONE}
	assert_that(_press(targeting, &"skill_9").kind).is_equal(&"none")
	assert_int(targeting.selected).is_equal(3)
	assert_array(_numbers).contains_exactly([9])
	assert_array(_asked).is_empty()


func test_a_refusal_keeps_the_selection_even_with_auto_targeting() -> void:
	for selected: int in [3, Targeting.NONE]:
		var targeting := _selected(selected, true)
		_answer = _damage()
		_answer.refusal = SkillTurn.Refusal.COOLDOWN
		var command := _press(targeting, &"skill_1")
		assert_that(command.kind).is_equal(&"refused")
		assert_int(command.refusal).is_equal(SkillTurn.Refusal.COOLDOWN)
		assert_int(targeting.selected).is_equal(selected)
	assert_array(_asked).is_empty()


func test_a_heal_needs_no_target() -> void:
	var targeting := _selected(3)
	_answer = {"known": true, "needs_target": false, "refusal": SkillTurn.Refusal.NONE}
	var command := _press(targeting, &"skill_2")
	assert_that(command.kind).is_equal(&"attack")
	assert_that(command.attack_id).is_equal(&"skill_2")
	assert_int(command.enemy).is_equal(Targeting.NONE)
	assert_int(targeting.selected).is_equal(3)


func test_a_damage_skill_attacks_the_selected_enemy() -> void:
	var targeting := _selected(3)
	var command := _press(targeting, &"skill_3")
	assert_that(command.kind).is_equal(&"attack")
	assert_that(command.attack_id).is_equal(&"skill_3")
	assert_int(command.enemy).is_equal(3)
	assert_array(_numbers).contains_exactly([3])


func test_auto_targeting_selects_first_and_the_next_press_attacks() -> void:
	var targeting := _selected(Targeting.NONE, true)
	assert_that(_press(targeting, &"skill_1").kind).is_equal(&"none")
	assert_int(targeting.selected).is_equal(NEAREST)
	assert_array(_asked).contains_exactly([&"skill_1"])
	var command := _press(targeting, &"skill_1")
	assert_that(command.kind).is_equal(&"attack")
	assert_int(command.enemy).is_equal(NEAREST)


func test_without_a_target_the_use_is_refused_for_no_target() -> void:
	var off := _selected(Targeting.NONE)
	var command := _press(off, &"skill_1")
	assert_that(command.kind).is_equal(&"refused")
	assert_int(command.refusal).is_equal(SkillTurn.Refusal.NO_TARGET)
	assert_int(off.selected).is_equal(Targeting.NONE)
	_empty = true
	var on := _selected(Targeting.NONE, true)
	command = _press(on, &"skill_1")
	assert_that(command.kind).is_equal(&"refused")
	assert_int(command.refusal).is_equal(SkillTurn.Refusal.NO_TARGET)
	assert_int(on.selected).is_equal(Targeting.NONE)


func test_the_other_actions_give_the_commands_of_before() -> void:
	var targeting := _selected(3)
	assert_that(_press(targeting, &"attack_melee").attack_id).is_equal(&"melee")
	assert_that(_press(targeting, &"fire").attack_id).is_equal(&"ranged")
	assert_that(_press(targeting, &"move_up").kind).is_equal(&"move")
	assert_that(_press(targeting, &"wait_turn").kind).is_equal(&"wait")
	assert_that(_press(targeting, &"confirm").kind).is_equal(&"none")
	assert_array(_numbers).is_empty()
	var nothing := _selected(Targeting.NONE)
	assert_that(_press(nothing, &"attack_melee").kind).is_equal(&"none")
	assert_that(_press(targeting, &"restart").kind).is_equal(&"restart")
	assert_int(targeting.selected).is_equal(Targeting.NONE)


func test_an_inline_attack_called_skill_1_is_not_a_number_key() -> void:
	var resource := C.fixed(100, 1, 1)
	resource.player.attacks.append(C.attack(&"skill_1", 1, 80, 1, 1))
	var engine := C.engine([F.map(&"field", Vector2i(0, 0), ["@E.", "...", "..."])], resource)
	var targeting := Targeting.new()
	targeting.selected = engine.enemy_at(Vector2i(1, 0))
	var selected := targeting.selected
	var command := targeting.handle(&"skill_1", engine.enemy_ids, engine.skills.check_numbered)
	assert_that(command.kind).is_equal(&"none")
	assert_int(targeting.selected).is_equal(selected)
	assert_int(engine.state.turn).is_equal(0)
	assert_bool(engine.attack(&"skill_1", Vector2i(1, 0))).is_true()
	assert_that(engine.state.outcomes[0].attack_id).is_equal(&"skill_1")
