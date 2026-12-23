extends Control
## Main game screen 3/3: Nonogram (loaded from .txt).

@export var puzzle_path: String = "res://data/nonogram/puzzle_01.txt"

@onready var nonogram_board: Control = %NonogramBoard
@onready var status_label: Label = %StatusLabel

var _has_load_error: bool = false


func _ready() -> void:
	LocaleService.locale_changed.connect(_on_locale_changed)
	nonogram_board.puzzle_solved.connect(_on_puzzle_solved)

	if not nonogram_board.load_puzzle_file(puzzle_path):
		_has_load_error = true
	_apply_translations()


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
