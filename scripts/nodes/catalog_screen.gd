class_name CatalogScreen
extends Control
## The catalog screen (specs/007-data-layer/contracts/view-and-input.md "Catalog screen";
## research.md R10): a list with the headings items, skills and monsters and the entries by
## translated name; the selected entry's name, description and rows (CatalogView). It never touches
## the world: the world demo gives it the actions while it is open.

## Emitted when the screen closes (toggle_catalog or cancel).
signal closed

## The selected Skill, Monster or Item; null before the screen was opened.
var selected_entry: Variant = null

## Per list index, the entry, or null for a heading.
var _entries: Array = []
## Taken when the screen opens. No turns can pass while it is visible.
var _shortcuts: Dictionary = {}

@onready var _list: ItemList = $List
@onready var _shortcut: Label = $Shortcut
@onready var _name_label: Label = $NameLabel
@onready var _description_label: Label = $DescriptionLabel
@onready var _values_label: Label = $ValuesLabel


func _ready() -> void:
	_list.item_selected.connect(select_index)


## Fills the list from catalog, shows the screen and selects the first entry.
func open(catalog: Catalog, shortcuts: Dictionary = {}) -> void:
	_shortcuts = shortcuts
	_list.clear()
	_entries.clear()
	_add_group("catalog.group.items", catalog.items)
	_add_group("catalog.group.skills", catalog.skills)
	_add_group("catalog.group.monsters", catalog.monsters)
	visible = true
	select_index(_next_entry(-1, 1))


## Hides the screen and emits closed.
func close() -> void:
	visible = false
	closed.emit()


## One action while the screen is open: toggle_catalog and cancel close it, move_up and move_down
## select the previous or next entry (headings are skipped); every other action does nothing.
func handle_action(action: StringName) -> void:
	match action:
		&"toggle_catalog", &"cancel":
			close()
		&"move_up":
			select_index(_next_entry(_list_index(), -1))
		&"move_down":
			select_index(_next_entry(_list_index(), 1))


## Selects the entry at list index and shows it; a heading or an index outside the list changes
## nothing.
func select_index(index: int) -> void:
	if index < 0 or index >= _entries.size() or _entries[index] == null:
		return
	selected_entry = _entries[index]
	_list.select(index)
	_list.ensure_current_is_visible()
	_name_label.text = tr(selected_entry.name_key)
	_shortcut.text = ""
	if selected_entry is Skill and _shortcuts.has(selected_entry.id):
		_shortcut.text = "[%s]" % _shortcuts[selected_entry.id]
	_description_label.text = tr(selected_entry.description_key)
	var lines := PackedStringArray()
	for row: Dictionary in CatalogView.rows(selected_entry):
		lines.append("%s: %s" % [tr(row.label_key), _value_text(row)])
	_values_label.text = "\n".join(lines)


func _add_group(heading_key: String, entries: Array) -> void:
	var heading := _list.add_item(tr(heading_key))
	_list.set_item_selectable(heading, false)
	_list.set_item_custom_fg_color(heading, Color(1.0, 0.95, 0.4))
	_entries.append(null)
	for entry: Variant in entries:
		_list.add_item(tr(entry.name_key))
		_entries.append(entry)


## The list index of the selected entry, or -1.
func _list_index() -> int:
	return _entries.find(selected_entry) if selected_entry != null else -1


## The index of the next entry from index in step direction (1 or -1), or index when there is none.
func _next_entry(index: int, step: int) -> int:
	var next := index + step
	while next >= 0 and next < _entries.size():
		if _entries[next] != null:
			return next
		next += step
	return index


## A row's value as shown: a number or glyph as it is, keys translated and joined by commas; a key
## without a translation shows its last part (a personality id without a name row).
func _value_text(row: Dictionary) -> String:
	if row.has("value"):
		return str(row.value)
	var names := PackedStringArray()
	for key: String in row.value_keys:
		var text := tr(key)
		names.append(text if text != key else key.get_slice(".", key.get_slice_count(".") - 1))
	return ", ".join(names)
