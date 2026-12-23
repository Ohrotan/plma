extends Control
## Main game screen 3/3: Nonogram (loaded from .txt).

@export var puzzle_path: String = "res://data/nonogram/puzzle_01.txt"

@onready var nonogram_board: Control = %NonogramBoard
@onready var status_label: Label = %StatusLabel

var _has_load_error: bool = false


func _ready() -> void:
	LocaleService.locale_changed.connect(_on_locale_changed)
	nonogram_board.puzzle_solved.connect(_on_puzzle_solved)
	nonogram_board.wrong_input.connect(_on_wrong_input)
	nonogram_board.state_modified.connect(_on_board_state_modified)

	if not nonogram_board.load_puzzle_file(puzzle_path):
		_has_load_error = true
	else:
		var saved_state: Dictionary = GameSession.load_game_state(GameSession.MiniGame.NONOGRAM)
		if not saved_state.is_empty():
			nonogram_board.import_state(saved_state)
	_apply_translations()


func _exit_tree() -> void:
	if not _has_load_error and not nonogram_board.is_solved():
		GameSession.save_game_state(GameSession.MiniGame.NONOGRAM, nonogram_board.export_state())


func _apply_translations() -> void:
	if _has_load_error:
		status_label.text = LocaleService.t("game.nonogram.load_error")
	elif nonogram_board.is_solved():
		status_label.text = LocaleService.t("game.nonogram.solved")
	else:
		status_label.text = ""


func _on_locale_changed(_new_locale: String) -> void:
	_apply_translations()


func _on_puzzle_solved() -> void:
	status_label.text = LocaleService.t("game.nonogram.solved")
	status_label.add_theme_color_override("font_color", Color(0.45, 0.92, 0.62, 1.0))
	GameSession.pass_current_game()


func _on_board_state_modified() -> void:
	GameSession.save_game_state(GameSession.MiniGame.NONOGRAM, nonogram_board.export_state())


func _on_wrong_input() -> void:
	GameSession.apply_wrong_input_penalty()
