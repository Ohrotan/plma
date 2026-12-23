extends Node
## Centralized scene navigation service.

const TITLE_SCENE := "res://scenes/screens/title_screen.tscn"
const INTRO_SCENE := "res://scenes/screens/intro_screen.tscn"
const SUDOKU_SCENE := "res://scenes/screens/sudoku_screen.tscn"
const KENKEN_SCENE := "res://scenes/screens/kenken_screen.tscn"
const NONOGRAM_SCENE := "res://scenes/screens/nonogram_screen.tscn"
const ENDING_SCENE := "res://scenes/screens/ending_screen.tscn"

var _is_transitioning: bool = false


func go_to_title() -> void:
	go_to(TITLE_SCENE)


func go_to_intro() -> void:
	go_to(INTRO_SCENE)


func go_to_sudoku() -> void:
	go_to(SUDOKU_SCENE)


func go_to_kenken() -> void:
	go_to(KENKEN_SCENE)


func go_to_nonogram() -> void:
	go_to(NONOGRAM_SCENE)


func go_to_ending() -> void:
	go_to(ENDING_SCENE)


func go_to(scene_path: String) -> void:
	if _is_transitioning:
		return

	if not ResourceLoader.exists(scene_path):
		push_error("SceneRouter: Scene not found -> %s" % scene_path)
		return

	_is_transitioning = true
	var err := get_tree().change_scene_to_file(scene_path)
	if err != OK:
		push_error("SceneRouter: Failed to change scene to %s (error %d)" % [scene_path, err])
	_is_transitioning = false
