extends Control
## Main game screen 1/3: Sudoku (loaded from .txt).
## Supports memo notes and persists progress across timeouts/returns.

@export var puzzle_path: String = "res://data/sudoku/puzzle_01.txt"

@onready var sudoku_board: Control = %SudokuBoard
@onready var status_label: Label = %StatusLabel
@onready var note_toggle_button: Button = %NoteToggleButton
@onready var keypad_grid: GridContainer = %KeypadGrid

var _clear_button: Button
var _has_load_error: bool = false


func _ready() -> void:
	_build_keypad()

	LocaleService.locale_changed.connect(_on_locale_changed)
	sudoku_board.puzzle_solved.connect(_on_puzzle_solved)
	sudoku_board.cell_changed.connect(_on_cell_changed)
	sudoku_board.state_modified.connect(_on_board_state_modified)
	note_toggle_button.toggled.connect(_on_note_mode_toggled)

	_apply_translations()
	if not sudoku_board.load_puzzle_file(puzzle_path):
		_has_load_error = true
		status_label.text = LocaleService.t("game.sudoku.load_error")
		return

	var saved_state: Dictionary = GameSession.load_game_state(GameSession.MiniGame.SUDOKU)
	if not saved_state.is_empty():
		sudoku_board.import_state(saved_state)


func _exit_tree() -> void:
	if not _has_load_error and not sudoku_board.is_solved():
		GameSession.save_game_state(GameSession.MiniGame.SUDOKU, sudoku_board.export_state())


func _build_keypad() -> void:
	for num in range(1, 10):
		var btn := _create_keypad_button(str(num), Color(0.18, 0.21, 0.29, 1.0))
		btn.pressed.connect(_on_number_pressed.bind(num))
		keypad_grid.add_child(btn)

	_clear_button = _create_keypad_button(LocaleService.t("game.sudoku.clear_button"), Color(0.32, 0.18, 0.21, 1.0))
	_clear_button.add_theme_font_size_override("font_size", 26)
	_clear_button.pressed.connect(_on_clear_pressed)
	keypad_grid.add_child(_clear_button)


func _create_keypad_button(label_text: String, bg_color: Color) -> Button:
	var btn := Button.new()
	btn.text = label_text
	btn.custom_minimum_size = Vector2(116, 72)
	btn.focus_mode = Control.FOCUS_NONE
	btn.add_theme_font_size_override("font_size", 32)

	var normal := StyleBoxFlat.new()
	normal.bg_color = bg_color
	normal.set_corner_radius_all(14)
	normal.border_color = Color(0.32, 0.36, 0.48, 0.8)
	normal.set_border_width_all(1)

	var pressed := StyleBoxFlat.new()
	pressed.bg_color = bg_color.lightened(0.18)
	pressed.set_corner_radius_all(14)

	btn.add_theme_stylebox_override("normal", normal)
	btn.add_theme_stylebox_override("hover", normal)
	btn.add_theme_stylebox_override("pressed", pressed)
	btn.add_theme_stylebox_override("focus", normal)
	return btn


func _update_note_button_style() -> void:
	var on :bool = sudoku_board.is_note_mode()
	note_toggle_button.text = LocaleService.t("game.sudoku.note_on" if on else "game.sudoku.note_off")
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.20, 0.38, 0.56, 1.0) if on else Color(0.16, 0.18, 0.25, 1.0)
	style.border_color = Color(0.49, 0.77, 1.0, 1.0) if on else Color(0.36, 0.40, 0.52, 0.9)
	style.set_border_width_all(2)
	style.set_corner_radius_all(12)
	style.content_margin_left = 20
	style.content_margin_top = 8
	style.content_margin_right = 20
	style.content_margin_bottom = 8
	note_toggle_button.add_theme_stylebox_override("normal", style)
	note_toggle_button.add_theme_stylebox_override("hover", style)
	note_toggle_button.add_theme_stylebox_override("pressed", style)
	note_toggle_button.add_theme_stylebox_override("focus", style)


func _apply_translations() -> void:
	_update_note_button_style()
	if _clear_button != null:
		_clear_button.text = LocaleService.t("game.sudoku.clear_button")
	if _has_load_error:
		status_label.text = LocaleService.t("game.sudoku.load_error")
	elif sudoku_board.is_solved():
		status_label.text = LocaleService.t("game.sudoku.solved")
	else:
		status_label.text = ""


func _on_locale_changed(_new_locale: String) -> void:
	_apply_translations()


func _on_note_mode_toggled(toggled_on: bool) -> void:
	sudoku_board.set_note_mode(toggled_on)
	_update_note_button_style()


func _on_number_pressed(num: int) -> void:
	sudoku_board.input_number(num)


func _on_clear_pressed() -> void:
	sudoku_board.clear_selected_cell()


func _on_board_state_modified() -> void:
	GameSession.save_game_state(GameSession.MiniGame.SUDOKU, sudoku_board.export_state())


func _on_cell_changed(_row: int, _col: int, value: int, is_conflict: bool) -> void:
	if value != 0 and is_conflict:
		GameSession.apply_wrong_input_penalty()


func _on_puzzle_solved() -> void:
	status_label.text = LocaleService.t("game.sudoku.solved")
	status_label.add_theme_color_override("font_color", Color(0.45, 0.92, 0.62, 1.0))
	GameSession.pass_current_game()
