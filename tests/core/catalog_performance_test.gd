extends GdUnitTestSuite
## The load time of a large catalog (specs/007-data-layer/spec.md SC-004; research.md R13): 500
## entries read from files and fully checked, median of 5 loads under 1 second.
## Expected green when written: it is a budget for code that already exists, not a new behavior.

const K := preload("res://tests/core/catalog_fixtures.gd")

const SKILLS := 300
const MONSTERS := 100
const ITEMS := 100
const RUNS := 5
const MIDDLE := 2
const BUDGET_USEC := 1000000


## 500 valid entries whose monsters, weapons and player name skills, so every rule runs.
static func _large() -> Dictionary:
	var data := K.plain()
	data.skills = []
	data.monsters = []
	data.items = []
	for index in SKILLS:
		data.skills.append(K.skill("skill_%d" % index, 1 + index % 6, 70, [1, 3]))
	for index in MONSTERS:
		var skills := ["skill_%d" % index, "skill_%d" % (index + MONSTERS)]
		data.monsters.append(
			K.monster("monster_%d" % index, char(0x41 + index % 26), [6, 0, 10], skills)
		)
	for index in ITEMS:
		(
			data
			. items
			. append(
				{
					"id": "item_%d" % index,
					"name_key": "item.item_%d.name" % index,
					"description_key": "item.item_%d.description" % index,
					"category": "weapon",
					"weight": 10,
					"max_stack": 1,
					"permanent": false,
					"skills": ["skill_%d" % (index + 2 * MONSTERS)],
				}
			)
		)
	data.player["melee"] = "skill_0"
	data.player["ranged"] = "skill_5"
	data.player["skills"] = ["skill_1", "skill_2", "skill_3"]
	return data


func test_500_entries_load_in_under_one_second() -> void:
	var folder := K.write("performance", _large())
	var times: Array[int] = []
	for run in RUNS:
		var start := Time.get_ticks_usec()
		var result := CatalogParser.parse(folder)
		times.append(Time.get_ticks_usec() - start)
		assert_array(Array(result.errors)).is_empty()
		assert_int(result.catalog.skills.size()).is_equal(SKILLS)
		assert_int(result.catalog.monsters.size()).is_equal(MONSTERS)
		assert_int(result.catalog.items.size()).is_equal(ITEMS)
	times.sort()
	var median := times[MIDDLE]
	(
		assert_int(median)
		. override_failure_message("median load %d us of %s" % [median, times])
		. is_less(BUDGET_USEC)
	)
