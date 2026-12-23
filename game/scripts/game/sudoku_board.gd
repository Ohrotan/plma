class_name SudokuBoard
extends Control
## Renders and manages a playable 9x9 Sudoku board loaded from a .txt file.

signal puzzle_loaded(file_path: String)
signal puzzle_solved()
signal cell_changed(row: int, col: int, value: int, is_conflict: bool)

const SudokuLoaderScript := preload("res://scripts/game/sudoku_loader.gd")

const GRID_SIZE: int = 9
const BOX_SIZE: int = 3
const CELL_SIZE: Vector2 = Vector2(66, 66)

const COLOR_BOARD_BG := Color(0.24, 0.27, 0.36, 1.0)
const COLOR_BOX_BG := Color(0.14, 0.16, 0.22, 1.0)
const COLOR_CELL_NORMAL := Color(0.11, 0.12, 0.17, 1.0)
const COLOR_CELL_RELATED := Color(0.16, 0.18, 0.26, 1.0)
const COLOR_CELL_SAME_VALUE := Color(0.20, 0.26, 0.38, 1.0)
const COLOR_CELL_SELECTED := Color(0.27, 0.35, 0.52, 1.0)
const COLOR_CELL_CONFLICT := Color(0.42, 0.16, 0.19, 1.0)

const COLOR_BORDER_DEFAULT := Color(0.22, 0.25, 0.33, 1.0)
const COLOR_BORDER_SELECTED := Color(0.95, 0.84, 0.56, 1.0)

const COLOR_TEXT_GIVEN := Color(0.96, 0.96, 0.98, 1.0)
const COLOR_TEXT_INPUT := Color(0.49, 0.77, 1.0, 1.0)
const COLOR_TEXT_CONFLICT := Color(1.0, 0.45, 0.45, 1.0)

var _given_grid: Array = []
var _grid: Array = []
var _cell_buttons: Array = []
var _selected_row: int = -1
var _selected_col: int = -1
var _is_solved: bool = false
var _outer_grid: GridContainer


func _ready() -> void:
	_build_board_ui()


func load_puzzle_file(file_path: String) -> bool:
	var parsed: Array = SudokuLoaderScript.load_puzzle_from_txt(file_path)
	if parsed.is_empty():
		return false

	_given_grid.clear()
	_grid.clear()
	for r in range(GRID_SIZE):
		var given_row: Array[int] = []
		var work_row: Array[int] = []
		for c in range(GRID_SIZE):
			var value := int(parsed[r][c])
			given_row.append(value)
			work_row.append(value)
		_given_grid.append(given_row)
		_grid.append(work_row)

	_selected_row = -1
	_selected_col = -1
	_is_solved = false
	_refresh_visuals()
	puzzle_loaded.emit(file_path)
	return true


func input_number(number: int) -> void:
	if _is_solved:
		return
	if _selected_row < 0 or _selected_col < 0:
		return
	if _given_grid.is_empty():
		return
	if int(_given_grid[_selected_row][_selected_col]) != 0:
		return

	var sanitized := clampi(number, 0, 9)
	if int(_grid[_selected_row][_selected_col]) == sanitized:
		return

	_grid[_selected_row][_selected_col] = sanitized
	var conflict := _has_conflict(_selected_row, _selected_col)
	_refresh_visuals()
	cell_changed.emit(_selected_row, _selected_col, sanitized, conflict)

	if _check_solved():
		_is_solved = true
		puzzle_solved.emit()


func clear_selected_cell() -> void:
	input_number(0)


func is_solved() -> bool:
	return _is_solved


func _build_board_ui() -> void:
	if _outer_grid != null:
		return

	var board_frame := PanelContainer.new()
	board_frame.name = "BoardFrame"
	var frame_style := StyleBoxFlat.new()
	frame_style.bg_color = COLOR_BOARD_BG
	frame_style.content_margin_left = 4
	frame_style.content_margin_top = 4
	frame_style.content_margin_right = 4
	frame_style.content_margin_bottom = 4
	frame_style.set_corner_radius_all(12)
	board_frame.add_theme_stylebox_override("panel", frame_style)
	add_child(board_frame)

	_outer_grid = GridContainer.new()
	_outer_grid.columns = BOX_SIZE
	_outer_grid.add_theme_constant_override("h_separation", 4)
	_outer_grid.add_theme_constant_override("v_separation", 4)
	board_frame.add_child(_outer_grid)

	_cell_buttons.clear()
	for r in range(GRID_SIZE):
		var row_buttons: Array = []
		row_buttons.resize(GRID_SIZE)
		_cell_buttons.append(row_buttons)

	for box_r in range(BOX_SIZE):
		for box_c in range(BOX_SIZE):
			var box_panel := PanelContainer.new()
			var box_style := StyleBoxFlat.new()
			box_style.bg_color = COLOR_BOX_BG
			box_style.content_margin_left = 2
			box_style.content_margin_top = 2
			box_style.content_margin_right = 2
			box_style.content_margin_bottom = 2
			box_panel.add_theme_stylebox_override("panel", box_style)
			_outer_grid.add_child(box_panel)

			var box_grid := GridContainer.new()
			box_grid.columns = BOX_SIZE
			box_grid.add_theme_constant_override("h_separation", 2)
			box_grid.add_theme_constant_override("v_separation", 2)
			box_panel.add_child(box_grid)

			for local_r in range(BOX_SIZE):
				for local_c in range(BOX_SIZE):
					var r := box_r * BOX_SIZE + local_r
					var c := box_c * BOX_SIZE + local_c
					var btn := Button.new()
					btn.custom_minimum_size = CELL_SIZE
					btn.focus_mode = Control.FOCUS_NONE
					btn.add_theme_font_size_override("font_size", 32)
					btn.pressed.connect(_on_cell_pressed.bind(r, c))
					box_grid.add_child(btn)
					_cell_buttons[r][c] = btn

	var total_size := board_frame.get_combined_minimum_size()
	custom_minimum_size = total_size


func _on_cell_pressed(row: int, col: int) -> void:
	_selected_row = row
	_selected_col = col
	_refresh_visuals()


func _refresh_visuals() -> void:
	if _grid.is_empty():
		return

	var selected_value := 0
	if _selected_row >= 0 and _selected_col >= 0:
		selected_value = int(_grid[_selected_row][_selected_col])

	for r in range(GRID_SIZE):
		for c in range(GRID_SIZE):
			var btn: Button = _cell_buttons[r][c]
			var value := int(_grid[r][c])
			var is_given := int(_given_grid[r][c]) != 0
			var is_selected := (r == _selected_row and c == _selected_col)
			var is_related := false
			if _selected_row >= 0 and _selected_col >= 0:
				var same_box := (r / BOX_SIZE == _selected_row / BOX_SIZE) and (c / BOX_SIZE == _selected_col / BOX_SIZE)
				is_related = (r == _selected_row or c == _selected_col or same_box)
			var is_same_value := (selected_value != 0 and value == selected_value)
			var is_conflict := _has_conflict(r, c)

			btn.text = "" if value == 0 else str(value)

			var bg_color := COLOR_CELL_NORMAL
			if is_conflict:
				bg_color = COLOR_CELL_CONFLICT
			elif is_selected:
				bg_color = COLOR_CELL_SELECTED
			elif is_same_value:
				bg_color = COLOR_CELL_SAME_VALUE
			elif is_related:
				bg_color = COLOR_CELL_RELATED

			var border_color := COLOR_BORDER_SELECTED if is_selected else COLOR_BORDER_DEFAULT
			var border_width := 3 if is_selected else 1

			var style := _make_cell_style(bg_color, border_color, border_width)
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


func _make_cell_style(bg_color: Color, border_color: Color, border_width: int) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = bg_color
	style.border_color = border_color
	style.set_border_width_all(border_width)
	style.set_corner_radius_all(4)
	style.content_margin_left = 0
	style.content_margin_top = 0
	style.content_margin_right = 0
	style.content_margin_bottom = 0
	return style


func _has_conflict(row: int, col: int) -> bool:
	var value := int(_grid[row][col])
	if value == 0:
		return false

	for i in range(GRID_SIZE):
		if i != col and int(_grid[row][i]) == value:
			return true
		if i != row and int(_grid[i][col]) == value:
			return true

	var start_r := (row / BOX_SIZE) * BOX_SIZE
	var start_c := (col / BOX_SIZE) * BOX_SIZE
	for r in range(start_r, start_r + BOX_SIZE):
		for c in range(start_c, start_c + BOX_SIZE):
			if (r != row or c != col) and int(_grid[r][c]) == value:
				return true

	return false


func _check_solved() -> bool:
	if _grid.is_empty():
		return false

	for r in range(GRID_SIZE):
		for c in range(GRID_SIZE):
			if int(_grid[r][c]) == 0 or _has_conflict(r, c):
				return false
	return true
