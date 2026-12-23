class_name KenKenBoard
extends Control
## Renders and manages a playable KenKen board loaded from a .txt file.
## Supports per-cell candidate memo notes (1..size) and state export/import for resuming later.

signal puzzle_loaded(file_path: String)
signal puzzle_solved()
signal cell_changed(row: int, col: int, value: int, is_wrong: bool)
signal state_modified()

const KenKenLoaderScript := preload("res://scripts/game/kenken_loader.gd")

const CELL_SIZE := Vector2(126, 126)

const CAGE_PALETTE: Array[Color] = [
	Color(0.14, 0.17, 0.25, 1.0),
	Color(0.16, 0.15, 0.23, 1.0),
	Color(0.13, 0.19, 0.22, 1.0),
	Color(0.19, 0.16, 0.20, 1.0),
	Color(0.15, 0.18, 0.20, 1.0),
	Color(0.18, 0.17, 0.25, 1.0),
]

const COLOR_SELECTED := Color(0.28, 0.37, 0.56, 1.0)
const COLOR_CONFLICT := Color(0.45, 0.17, 0.20, 1.0)
const COLOR_BORDER_DEFAULT := Color(0.28, 0.32, 0.44, 1.0)
const COLOR_BORDER_SELECTED := Color(0.95, 0.84, 0.56, 1.0)
const COLOR_TEXT_GIVEN := Color(0.96, 0.96, 0.98, 1.0)
const COLOR_TEXT_INPUT := Color(0.49, 0.77, 1.0, 1.0)
const COLOR_TEXT_CONFLICT := Color(1.0, 0.45, 0.45, 1.0)
const COLOR_TEXT_NOTE := Color(0.76, 0.84, 0.96, 0.92)

var _size: int = 0
var _given_grid: Array = []
var _grid: Array = []
var _notes: Array = []
var _cages: Array = []
var _cell_cage_index: Array = []
var _cell_cage_label: Array = []
var _cell_buttons: Array = []
var _note_labels: Array = []
var _selected_row: int = -1
var _selected_col: int = -1
var _note_mode: bool = false
var _is_solved: bool = false
var _frame: PanelContainer
var _grid_container: GridContainer


func load_puzzle_file(file_path: String) -> bool:
	var data: Dictionary = KenKenLoaderScript.load_puzzle_from_txt(file_path)
	if data.is_empty():
		return false

	_size = int(data["size"])
	_cages = data["cages"]
	_given_grid.clear()
	_grid.clear()
	_notes.clear()
	_cell_cage_index.clear()
	_cell_cage_label.clear()

	for r in range(_size):
		var given_row: Array[int] = []
		var work_row: Array[int] = []
		var notes_row: Array = []
		var cage_row: Array[int] = []
		var label_row: Array[String] = []
		for c in range(_size):
			var value := int(data["grid"][r][c])
			var cell_notes: Array[int] = []
			given_row.append(value)
			work_row.append(value)
			notes_row.append(cell_notes)
			cage_row.append(0)
			label_row.append("")
		_given_grid.append(given_row)
		_grid.append(work_row)
		_notes.append(notes_row)
		_cell_cage_index.append(cage_row)
		_cell_cage_label.append(label_row)

	for i in range(_cages.size()):
		var cage: Dictionary = _cages[i]
		var cells: Array = cage["cells"]
		var first_cell: Vector2i = cells[0]
		for coord in cells:
			var v: Vector2i = coord
			_cell_cage_index[v.x][v.y] = i
		var op_display := str(cage["op"])
		if op_display == "*":
			op_display = "×"
		elif op_display == "/":
			op_display = "÷"
		_cell_cage_label[first_cell.x][first_cell.y] = "%d%s" % [int(cage["target"]), op_display]

	_selected_row = -1
	_selected_col = -1
	_is_solved = false
	_rebuild_board_ui()
	_refresh_visuals()
	puzzle_loaded.emit(file_path)
	return true


func get_board_size() -> int:
	return _size


func set_note_mode(enabled: bool) -> void:
	_note_mode = enabled


func is_note_mode() -> bool:
	return _note_mode


func export_state() -> Dictionary:
	var saved_grid: Array = []
	var saved_notes: Array = []
	for r in range(_size):
		var row: Array[int] = []
		var notes_row: Array = []
		for c in range(_size):
			row.append(int(_grid[r][c]))
			notes_row.append((_notes[r][c] as Array).duplicate())
		saved_grid.append(row)
		saved_notes.append(notes_row)
	return {"grid": saved_grid, "notes": saved_notes}


func import_state(state: Dictionary) -> void:
	if state.is_empty() or _given_grid.is_empty():
		return
	var saved_grid: Variant = state.get("grid", [])
	if typeof(saved_grid) == TYPE_ARRAY and (saved_grid as Array).size() == _size:
		for r in range(_size):
			for c in range(_size):
				if int(_given_grid[r][c]) == 0:
					_grid[r][c] = int(saved_grid[r][c])
	var saved_notes: Variant = state.get("notes", [])
	if typeof(saved_notes) == TYPE_ARRAY and (saved_notes as Array).size() == _size:
		for r in range(_size):
			for c in range(_size):
				var cell_notes: Array[int] = []
				if int(_given_grid[r][c]) == 0 and typeof(saved_notes[r][c]) == TYPE_ARRAY:
					for n in (saved_notes[r][c] as Array):
						var ni := int(n)
						if ni >= 1 and ni <= _size and not cell_notes.has(ni):
							cell_notes.append(ni)
					cell_notes.sort()
				_notes[r][c] = cell_notes
	_refresh_visuals()


func input_number(number: int) -> void:
	if _is_solved or _selected_row < 0 or _selected_col < 0:
		return
	if int(_given_grid[_selected_row][_selected_col]) != 0:
		return

	var sanitized := clampi(number, 0, _size)
	var cell_notes: Array = _notes[_selected_row][_selected_col]

	if sanitized == 0:
		var cleared_any := int(_grid[_selected_row][_selected_col]) != 0 or not cell_notes.is_empty()
		if not cleared_any:
			return
		_grid[_selected_row][_selected_col] = 0
		cell_notes.clear()
		_refresh_visuals()
		cell_changed.emit(_selected_row, _selected_col, 0, false)
		state_modified.emit()
		return

	if _note_mode:
		_grid[_selected_row][_selected_col] = 0
		if cell_notes.has(sanitized):
			cell_notes.erase(sanitized)
		else:
			cell_notes.append(sanitized)
			cell_notes.sort()
		_refresh_visuals()
		state_modified.emit()
		return

	if int(_grid[_selected_row][_selected_col]) == sanitized and cell_notes.is_empty():
		return

	_grid[_selected_row][_selected_col] = sanitized
	cell_notes.clear()
	var is_wrong := false
	if sanitized != 0:
		var cage_idx := int(_cell_cage_index[_selected_row][_selected_col])
		var cage: Dictionary = _cages[cage_idx]
		is_wrong = _has_row_col_conflict(_selected_row, _selected_col) or (_is_cage_full(cage) and not _is_cage_satisfied(cage))
	_refresh_visuals()
	cell_changed.emit(_selected_row, _selected_col, sanitized, is_wrong)
	state_modified.emit()

	if _check_solved():
		_is_solved = true
		puzzle_solved.emit()


func clear_selected_cell() -> void:
	input_number(0)


func is_solved() -> bool:
	return _is_solved


func _rebuild_board_ui() -> void:
	if _frame != null:
		_frame.queue_free()

	_frame = PanelContainer.new()
	var frame_style := StyleBoxFlat.new()
	frame_style.bg_color = Color(0.24, 0.27, 0.36, 1.0)
	frame_style.set_corner_radius_all(14)
	frame_style.content_margin_left = 6
	frame_style.content_margin_top = 6
	frame_style.content_margin_right = 6
	frame_style.content_margin_bottom = 6
	_frame.add_theme_stylebox_override("panel", frame_style)
	add_child(_frame)

	_grid_container = GridContainer.new()
	_grid_container.columns = _size
	_grid_container.add_theme_constant_override("h_separation", 4)
	_grid_container.add_theme_constant_override("v_separation", 4)
	_frame.add_child(_grid_container)

	_cell_buttons.clear()
	_note_labels.clear()
	for r in range(_size):
		var row_buttons: Array = []
		var row_notes: Array = []
		for c in range(_size):
			var btn := Button.new()
			btn.custom_minimum_size = CELL_SIZE
			btn.focus_mode = Control.FOCUS_NONE
			btn.add_theme_font_size_override("font_size", 46)
			btn.pressed.connect(_on_cell_pressed.bind(r, c))

			var note_lbl := Label.new()
			note_lbl.set_anchors_preset(Control.PRESET_FULL_RECT)
			note_lbl.offset_top = 22.0
			note_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			note_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			note_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
			note_lbl.add_theme_font_size_override("font_size", 18)
			note_lbl.add_theme_color_override("font_color", COLOR_TEXT_NOTE)
			note_lbl.add_theme_constant_override("line_spacing", -4)
			btn.add_child(note_lbl)

			var clue_text := str(_cell_cage_label[r][c])
			if not clue_text.is_empty():
				var clue_lbl := Label.new()
				clue_lbl.text = clue_text
				clue_lbl.position = Vector2(10, 6)
				clue_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
				clue_lbl.add_theme_font_size_override("font_size", 22)
				clue_lbl.add_theme_color_override("font_color", Color(0.95, 0.84, 0.56, 1.0))
				btn.add_child(clue_lbl)

			_grid_container.add_child(btn)
			row_buttons.append(btn)
			row_notes.append(note_lbl)
		_cell_buttons.append(row_buttons)
		_note_labels.append(row_notes)

	custom_minimum_size = _frame.get_combined_minimum_size()


func _on_cell_pressed(row: int, col: int) -> void:
	_selected_row = row
	_selected_col = col
	_refresh_visuals()


func _format_notes(notes: Array) -> String:
	if notes.is_empty():
		return ""
	var cols := ceili(sqrt(float(_size)))
	var rows := ceili(float(_size) / float(cols))
	var lines: Array[String] = []
	for line_idx in range(rows):
		var parts: Array[String] = []
		for col_idx in range(cols):
			var d := line_idx * cols + col_idx + 1
			parts.append(str(d) if (d <= _size and notes.has(d)) else " ")
		lines.append(" ".join(parts))
	return "\n".join(lines)


func _refresh_visuals() -> void:
	for r in range(_size):
		for c in range(_size):
			var btn: Button = _cell_buttons[r][c]
			var note_lbl: Label = _note_labels[r][c]
			var value := int(_grid[r][c])
			var is_given := int(_given_grid[r][c]) != 0
			var is_selected := (r == _selected_row and c == _selected_col)
			var is_conflict := _has_row_col_conflict(r, c)
			var cage_idx := int(_cell_cage_index[r][c])

			btn.text = "" if value == 0 else str(value)
			if value == 0:
				note_lbl.text = _format_notes(_notes[r][c] as Array)
				note_lbl.visible = not note_lbl.text.is_empty()
			else:
				note_lbl.visible = false

			var bg_color: Color = CAGE_PALETTE[cage_idx % CAGE_PALETTE.size()]
			if is_conflict:
				bg_color = COLOR_CONFLICT
			elif is_selected:
				bg_color = COLOR_SELECTED

			var border_color := COLOR_BORDER_SELECTED if is_selected else COLOR_BORDER_DEFAULT
			var border_width := 4 if is_selected else 1
			var style := StyleBoxFlat.new()
			style.bg_color = bg_color
			style.border_color = border_color
			style.set_border_width_all(border_width)
			style.set_corner_radius_all(8)
			btn.add_theme_stylebox_override("normal", style)
			btn.add_theme_stylebox_override("hover", style)
			btn.add_theme_stylebox_override("pressed", style)
			btn.add_theme_stylebox_override("focus", style)

			var font_color := COLOR_TEXT_GIVEN if is_given else COLOR_TEXT_INPUT
			if is_conflict and not is_given:
				font_color = COLOR_TEXT_CONFLICT
			btn.add_theme_color_override("font_color", font_color)
			btn.add_theme_color_override("font_hover_color", font_color)
			btn.add_theme_color_override("font_pressed_color", font_color)
			btn.add_theme_color_override("font_focus_color", font_color)


func _has_row_col_conflict(row: int, col: int) -> bool:
	var value := int(_grid[row][col])
	if value == 0:
		return false
	for i in range(_size):
		if i != col and int(_grid[row][i]) == value:
			return true
		if i != row and int(_grid[i][col]) == value:
			return true
	return false


func _is_cage_full(cage: Dictionary) -> bool:
	for coord in cage["cells"]:
		var v: Vector2i = coord
		if int(_grid[v.x][v.y]) == 0:
			return false
	return true


func _is_cage_satisfied(cage: Dictionary) -> bool:
	var target := int(cage["target"])
	var op := str(cage["op"])
	var cells: Array = cage["cells"]
	var values: Array[int] = []
	for coord in cells:
		var v: Vector2i = coord
		var val := int(_grid[v.x][v.y])
		if val == 0:
			return false
		values.append(val)

	if values.size() == 1:
		return values[0] == target

	match op:
		"+":
			var sum_val := 0
			for val in values:
				sum_val += val
			return sum_val == target
		"*":
			var prod := 1
			for val in values:
				prod *= val
			return prod == target
		"-":
			var a := maxi(values[0], values[1])
			var b := mini(values[0], values[1])
			return (a - b) == target
		"/":
			var a := maxi(values[0], values[1])
			var b := mini(values[0], values[1])
			return b != 0 and a % b == 0 and (a / b) == target
	return false


func _check_solved() -> bool:
	for r in range(_size):
		for c in range(_size):
			if int(_grid[r][c]) == 0 or _has_row_col_conflict(r, c):
				return false
	for cage in _cages:
		if not _is_cage_satisfied(cage):
			return false
	return true
