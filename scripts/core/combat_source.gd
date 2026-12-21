class_name CombatSource
extends RefCounted
## The effective combat data of a world (specs/007-data-layer/data-model.md "CombatSource";
## research.md R3): inline data as it is, or a CombatResource whose player and enemy kinds come
## from the catalog folder it names, in the order of its monster list.


## {resource: CombatResource, catalog: Catalog, errors: PackedStringArray}. resource is the given
## object for inline data (and null for null); catalog is null without a catalog folder. errors are
## the catalog's messages, without the "combat: " that WorldParser adds.
static func resolve(resource: CombatResource) -> Dictionary:
	var result := {"resource": resource, "catalog": null, "errors": PackedStringArray()}
	if resource == null or resource.catalog_dir.is_empty():
		return result
	var parsed := CatalogParser.parse(resource.catalog_dir)
	var catalog := parsed.catalog
	var effective := CombatResource.new()
	effective.rng_seed = resource.rng_seed
	effective.hit_chance_min = resource.hit_chance_min
	effective.hit_chance_max = resource.hit_chance_max
	effective.catalog_dir = resource.catalog_dir
	effective.monsters = resource.monsters.duplicate()
	if catalog.player != null:
		effective.player = catalog.player.combatant
	for id in resource.monsters:
		var monster := catalog.monster(id)
		if monster != null and not effective.enemy_kinds.has(monster):
			effective.enemy_kinds.append(monster)
	result.resource = effective
	result.catalog = catalog
	result.errors = parsed.errors
	_check_world(resource, parsed, result.errors)
	return result


## Messages D30 to D34, after the catalog's own messages. An unknown monster is not reported when
## monsters.json could not be used; a shared glyph only between monsters whose glyph is valid.
static func _check_world(
	resource: CombatResource, parsed: CatalogParseResult, errors: PackedStringArray
) -> void:
	if resource.player != null or not resource.enemy_kinds.is_empty():
		errors.append("combat data has both a catalog and its own player or enemy kinds")
	if resource.monsters.is_empty():
		errors.append("the world names no monsters")
	var named := {}
	var glyphs := {}
	for id in resource.monsters:
		if named.has(id):
			if named[id] == 1:
				errors.append("the world names monster '%s' twice" % id)
			named[id] += 1
			continue
		named[id] = 1
		var monster := parsed.catalog.monster(id)
		if monster == null:
			if not parsed.unusable.has(CatalogParser.MONSTERS):
				errors.append("the world names unknown monster '%s'" % id)
			continue
		var glyph := monster.glyph
		if glyph.length() != 1 or CombatParser.RESERVED_GLYPHS.has(glyph):
			continue
		if glyphs.has(glyph):
			errors.append("monsters '%s' and '%s' both use glyph '%s'" % [glyphs[glyph], id, glyph])
		else:
			glyphs[glyph] = id
