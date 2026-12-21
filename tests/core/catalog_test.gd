extends GdUnitTestSuite
## The typed catalog entries (specs/007-data-layer/data-model.md "Catalog", "Skill"): a basic skill
## and the lookups by id.


static func _skill(id: StringName, effect: Skill.Effect = Skill.Effect.DAMAGE) -> Skill:
	var skill := Skill.new()
	skill.id = id
	skill.effect = effect
	return skill


static func _catalog() -> Catalog:
	var catalog := Catalog.new()
	catalog.skills.append(_skill(&"strike"))
	catalog.skills.append(_skill(&"mend", Skill.Effect.HEAL))
	catalog.skills.append(_skill(&"spare"))
	var monster := Monster.new()
	monster.id = &"raider"
	catalog.monsters.append(monster)
	var item := Item.new()
	item.id = &"spare"
	catalog.items.append(item)
	var pipe := Item.new()
	pipe.id = &"pipe"
	catalog.items.append(pipe)
	return catalog


func test_a_damage_skill_without_area_cost_or_cooldown_is_basic() -> void:
	assert_bool(_skill(&"strike").is_basic()).is_true()


func test_each_condition_of_a_basic_skill() -> void:
	assert_bool(_skill(&"mend", Skill.Effect.HEAL).is_basic()).is_false()
	var wide := _skill(&"wide")
	wide.radius = 1
	assert_bool(wide.is_basic()).is_false()
	var costly := _skill(&"costly")
	costly.cost = 1
	assert_bool(costly.is_basic()).is_false()
	var slow := _skill(&"slow")
	slow.cooldown = 1
	assert_bool(slow.is_basic()).is_false()


func test_a_skill_is_an_attack() -> void:
	var skill: AttackResource = _skill(&"strike")
	assert_object(skill).is_instanceof(AttackResource)
	assert_object(Monster.new()).is_instanceof(CombatantResource)


func test_lookups_give_the_entry_of_that_type() -> void:
	var catalog := _catalog()
	assert_that(catalog.skill(&"mend").id).is_equal(&"mend")
	assert_that(catalog.monster(&"raider").id).is_equal(&"raider")
	assert_that(catalog.item(&"pipe").id).is_equal(&"pipe")
	assert_object(catalog.skill(&"spare")).is_same(catalog.skills[2])
	assert_object(catalog.item(&"spare")).is_same(catalog.items[0])


func test_lookups_give_null_for_unknown_ids_and_ids_of_another_type() -> void:
	var catalog := _catalog()
	assert_object(catalog.skill(&"missing")).is_null()
	assert_object(catalog.monster(&"missing")).is_null()
	assert_object(catalog.item(&"missing")).is_null()
	assert_object(catalog.skill(&"pipe")).is_null()
	assert_object(catalog.monster(&"strike")).is_null()
	assert_object(catalog.item(&"raider")).is_null()


func test_an_empty_catalog_has_empty_lists() -> void:
	var catalog := Catalog.new()
	assert_array(catalog.skills).is_empty()
	assert_array(catalog.monsters).is_empty()
	assert_array(catalog.items).is_empty()
	assert_object(catalog.skill(&"strike")).is_null()
