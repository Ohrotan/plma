extends Control
## Base class for all popup mini-games.
## To add a new popup mini-game:
## 1. Extend this script under res://scripts/components/popup_games/
## 2. Implement get_game_id(), get_hint_key(), get_payload(), and setup()
## 3. Register it in PopupOverlay.POPUP_GAMES.

signal completed()
signal hint_changed(new_hint_text: String)


func get_game_id() -> String:
	return ""


func get_hint_key() -> String:
	return "popup.word.hint"


func get_payload() -> Dictionary:
	return {}


func setup(_payload: Dictionary, _rng: RandomNumberGenerator) -> void:
	pass
