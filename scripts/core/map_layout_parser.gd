class_name MapLayoutParser
extends RefCounted
## Turns map rows (MapLayoutResource.rows) into a MapLayout and reports every problem.
## Format and messages: specs/001-grid-turn-movement/contracts/map-layout-format.md.

const MAX_WIDTH := 40
const MAX_HEIGHT := 22
const WALL := "#"
const FLOOR := "."
const PLAYER := "@"
const ENEMY := "E"


## With require_player = false a missing '@' is not an error (maps of a world, Spec 002);
## a second '@' always is. Every character of enemy_glyphs is an enemy start (the glyphs of the
## enemy kinds, Spec 003); its character is kept in MapLayout.enemy_glyphs.
static func parse(
	rows: PackedStringArray, require_player: bool = true, enemy_glyphs: String = ENEMY
) -> MapLayoutParseResult:
	var result := MapLayoutParseResult.new()
	if rows.is_empty():
		result.errors.append("the map has no rows")
		return result
	var width := rows[0].length()
	var height := rows.size()
	if width == 0:
		result.errors.append("row 0 is empty")
		return result

	var walls := PackedByteArray()
	walls.resize(width * height)
	var player := Vector2i.ZERO
	var player_found := false
	var enemies: Array[Vector2i] = []
	var glyphs := PackedStringArray()

	for y in height:
		var row := rows[y]
		if row.length() != width:
			result.errors.append(
				"row %d has %d cells, expected %d (the length of row 0)" % [y, row.length(), width]
			)
		for x in mini(row.length(), width):
			var character := row[x]
			if character == WALL:
				walls[y * width + x] = 1
			elif character == FLOOR:
				pass
			elif character == PLAYER:
				if player_found:
					(
						result
						. errors
						. append(
							(
								"row %d, column %d: a second player start '@' (the first is at row %d, column %d)"
								% [y, x, player.y, player.x]
							)
						)
					)
				else:
					player = Vector2i(x, y)
					player_found = true
			elif enemy_glyphs.contains(character):
				enemies.append(Vector2i(x, y))
				glyphs.append(character)
			else:
				result.errors.append(
					(
						"row %d, column %d: unknown character '%s' (use # . @ %s)"
						% [y, x, character, _spaced(enemy_glyphs)]
					)
				)

	if not player_found and require_player:
		result.errors.append("the map has no player start '@'")
	if width > MAX_WIDTH or height > MAX_HEIGHT:
		result.errors.append(
			(
				"the map is %d x %d cells; at most %d x %d fit the screen"
				% [width, height, MAX_WIDTH, MAX_HEIGHT]
			)
		)
	if result.errors.is_empty():
		result.layout = MapLayout.new(width, height, walls, player, enemies, player_found, glyphs)
	return result


## "EB" -> "E B", for the list of allowed characters in the message.
static func _spaced(characters: String) -> String:
	var parts := PackedStringArray()
	for character in characters:
		parts.append(character)
	return " ".join(parts)
