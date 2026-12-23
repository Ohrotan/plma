extends Control
## Ending screen shown after all 3 main mini-games are passed.

@onready var character_label: Label = %CharacterLabel
@onready var dialogue_label: Label = %DialogueLabel
@onready var restart_button: Button = %RestartButton


func _ready() -> void:
	LocaleService.locale_changed.connect(_on_locale_changed)
	restart_button.pressed.connect(_on_restart_pressed)
	_apply_translations()


func _apply_translations() -> void:
	character_label.text = LocaleService.t("intro.character_placeholder")
	dialogue_label.text = LocaleService.t("ending.dialogue")
	restart_button.text = LocaleService.t("ending.restart_button")


func _on_locale_changed(_new_locale: String) -> void:
	_apply_translations()


func _on_restart_pressed() -> void:
	GameSession.end_run_to_title()
