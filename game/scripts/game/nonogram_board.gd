class_name NonogramBoard
extends Control
## Renders and manages a playable Nonogram board loaded from a .txt file.
## Supports X memo marks for empty cells and state export/import for resuming later.

signal puzzle_loaded(file_path: String)
signal puzzle_solved()
signal wrong_input()
signal state_modified()

const NonogramLoaderScript := preload("res://scripts/game/nonogram_loader.gd")

const CELL_SIZE := Vector2(82, 82)
const CLUE_WIDTH: float = 96.0
const CLUE_HEIGHT: float = 84.0

const COLOR_FILLED_FIXED := Color(0.76, 0.80, 0.90, 1.0)
const COLOR_FILLED_PLAYER := Color(0.29, 0.72, 0.98, 1.0)
const COLOR_EMPTY_FIXED := Color(0.11, 0.12, 0.17, 1.0)
const COLOR_EMPTY_EDITABLE := Color(0.16, 0.18, 0.25, 1.0)
const COLOR_MARK_BG := Color(0.21, 0.19, 0.24, 1.0)
const COLOR_TEXT_MARK := Color(0.86, 0.74, 0.50, 0.95)
const COLOR_BORDER_FIXED := Color(0.24, 0.27, 0.36, 1.0)
const COLOR_BORDER_EDITABLE := Color(0.95, 0.84, 0.56, 0.9)

var _size: int = 0
var _solution: Array = []
var _preset: Array = []
var _state: Array = []
var _marks: Array = []
var _cell_buttons: Array = []
var _note_mode: bool = false
var _is_solved: bool = false
var _frame: PanelContainer


func load_puzzle_file(file_path: String) -> bool:
	var data: Dictionary = NonogramLoaderScript.load_puzzle_from_txt(file_path)
	if data.is_empty():
		return false

	_size = int(data["size"])
	_solution = data["solution"]
	_preset = data["preset"]
	_state.clear()
	_marks.clear()

	for r in range(_size):
		var row: Array[int] = []
		var mark_row: Array[int] = []
		for c in range(_size):
			var p := str(_preset[r][c])
			if p == "1":
				row.append(1)
			else:
				row.append(0)
			mark_row.append(0)
		_state.append(row)
		_marks.append(mark_row)

	_is_solved = false
	_rebuild_board_ui()
	_refresh_visuals()
	puzzle_loaded.emit(file_path)
	return true


func set_note_mode(enabled: bool) -> void:
	_note_mode = enabled


func is_note_mode() -> bool:
	return _note_mode


func is_solved() -> bool:
	return _is_solved


func export_state() -> Dictionary:
	var saved_state: Array = []
	var saved_marks: Array = []
	for r in range(_size):
		var row: Array[int] = []
		var mark_row: Array[int] = []
		for c in range(_size):
			row.append(int(_state[r][c]))
			mark_row.append(int(_marks[r][c]))
		saved_state.append(row)
		saved_marks.append(mark_row)
	return {"state": saved_state, "marks": saved_marks}


func import_state(data: Dictionary) -> void:
	if data.is_empty() or _preset.is_empty():
		return
	var saved_state: Variant = data.get("state", [])
	if typeof(saved_state) == TYPE_ARRAY and (saved_state as Array).size() == _size:
		for r in range(_size):
			for c in range(_size):
				if str(_preset[r][c]) == "?":
					_state[r][c] = 1 if int(saved_state[r][c]) == 1 else 0
	var saved_marks: Variant = data.get("marks", [])
	if typeof(saved_marks) == TYPE_ARRAY and (saved_marks as Array).size() == _size:
		for r in range(_size):
			for c in range(_size):
				if str(_preset[r][c]) == "?":
					_marks[r][c] = 1 if int(saved_marks[r][c]) == 1 else 0
	_refresh_visuals()


func _rebuild_board_ui() -> void:
	if _frame != null:
		_frame.queue_free()

	_frame = PanelContainer.new()
	var frame_style := StyleBoxFlat.new()
	frame_style.bg_color = Color(0.12, 0.14, 0.20, 1.0)
	frame_style.border_color = Color(0.28, 0.31, 0.42, 1.0)
	frame_style.set_border_width_all(2)
	frame_style.set_corner_radius_all(16)
	frame_style.content_margin_left = 14
	frame_style.content_margin_top = 14
	frame_style.content_margin_right = 14
	frame_style.content_margin_bottom = 14
	_frame.add_theme_stylebox_override("panel", frame_style)
	add_child(_frame)

	var grid := GridContainer.new()
	grid.columns = _size + 1
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 6)
	_frame.add_child(grid)

	# Top-left corner spacer
	var corner := Control.new()
	corner.custom_minimum_size = Vector2(CLUE_WIDTH, CLUE_HEIGHT)
	grid.add_child(corner)

	# Column clues
	for c in range(_size):
		var col_vals: Array = []
		for r in range(_size):
			col_vals.append(_solution[r][c])
		var clues: Array[int] = NonogramLoaderScript.compute_line_clues(col_vals)
		var lbl := Label.new()
		lbl.custom_minimum_size = Vector2(CELL_SIZE.x, CLUE_HEIGHT)
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
		lbl.add_theme_font_size_override("font_size", 24)
		lbl.add_theme_color_override("font_color", Color(0.95, 0.84, 0.56, 1.0))
		lbl.text = "\n".join(clues.map(func(v): return str(v)))
		grid.add_child(lbl)

	# Rows: row clue + cells
	_cell_buttons.clear()
	for r in range(_size):
		var row_clues: Array[int] = NonogramLoaderScript.compute_line_clues(_solution[r])
		var rlbl := Label.new()
		rlbl.custom_minimum_size = Vector2(CLUE_WIDTH, CELL_SIZE.y)
		rlbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		rlbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		rlbl.add_theme_font_size_override("font_size", 24)
		rlbl.add_theme_color_override("font_color", Color(0.95, 0.84, 0.56, 1.0))
		rlbl.text = " ".join(row_clues.map(func(v): return str(v))) + "  "
		grid.add_child(rlbl)

		var row_buttons: Array = []
		for c in range(_size):
			var btn := Button.new()
			btn.custom_minimum_size = CELL_SIZE
			btn.focus_mode = Control.FOCUS_NONE
			btn.add_theme_font_size_override("font_size", 32)
			btn.pressed.connect(_on_cell_pressed.bind(r, c))
			grid.add_child(btn)
			row_buttons.append(btn)
		_cell_buttons.append(row_buttons)

	custom_minimum_size = _frame.get_combined_minimum_size()


func _on_cell_pressed(row: int, col: int) -> void:
	if _is_solved:
		return
	if str(_preset[row][col]) != "?":
		return

	if _note_mode:
		_state[row][col] = 0
		var new_mark := 0 if int(_marks[row][col]) == 1 else 1
		_marks[row][col] = new_mark
		_refresh_visuals()
		state_modified.emit()
		return

	var new_val := 0 if int(_state[row][col]) == 1 else 1
	_state[row][col] = new_val
	_marks[row][col] = 0
	_refresh_visuals()
	if new_val != int(_solution[row][col]):
		wrong_input.emit()
	state_modified.emit()

	if _check_solved():
		_is_solved = true
		puzzle_solved.emit()


func _refresh_visuals() -> void:
	for r in range(_size):
		for c in range(_size):
			var btn: Button = _cell_buttons[r][c]
			var p := str(_preset[r][c])
			var filled := int(_state[r][c]) == 1
			var editable := (p == "?")
			var marked := editable and not filled and int(_marks[r][c]) == 1

			var bg_color := COLOR_EMPTY_FIXED
			var border_color := COLOR_BORDER_FIXED
			var border_width := 1

			if filled:
				bg_color = COLOR_FILLED_PLAYER if editable else COLOR_FILLED_FIXED
			elif editable:
				bg_color = COLOR_MARK_BG if marked else COLOR_EMPTY_EDITABLE
				border_color = COLOR_BORDER_EDITABLE
				border_width = 3

			if marked:
				btn.text = "×"
			elif editable and not filled:
				btn.text = "?"
			else:
				btn.text = ""

			var style := StyleBoxFlat.new()
			style.bg_color = bg_color
			style.border_color = border_color
			style.set_border_width_all(border_width)
			style.set_corner_radius_all(8)
			btn.add_theme_stylebox_override("normal", style)
			btn.add_theme_stylebox_override("hover", style)
			btn.add_theme_stylebox_override("pressed", style)
			btn.add_theme_stylebox_override("focus", style)
			btn.add_theme_color_override("font_color", COLOR_TEXT_MARK if marked else Color(0.95, 0.84, 0.56, 1.0))


func _check_solved() -> bool:
	for r in range(_size):
		for c in range(_size):
			if int(_state[r][c]) != int(_solution[r][c]):
				return false
	return true
