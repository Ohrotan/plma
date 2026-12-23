extends Control

const DIALOGUE_KEYS: Array[String] = [
	"intro.dialogue_1",
	"intro.dialogue_2",
]

var _dialogue_index: int = 0

@onready var situation_label: Label = %SituationLabel
@onready var character_label: Label = %CharacterLabel
@onready var dialogue_label: Label = %DialogueLabel
@onready var next_button: Button = %NextButton


func _ready() -> void:
	LocaleService.locale_changed.connect(_on_locale_changed)
	next_button.pressed.connect(_on_next_pressed)
	_apply_translations()


func _apply_translations() -> void:
	situation_label.text = LocaleService.t("intro.situation")
	character_label.text = LocaleService.t("intro.character_placeholder")
	next_button.text = LocaleService.t("intro.next_button")
	_update_dialogue_text()


func _update_dialogue_text() -> void:
	if _dialogue_index >= 0 and _dialogue_index < DIALOGUE_KEYS.size():
		dialogue_label.text = LocaleService.t(DIALOGUE_KEYS[_dialogue_index])


func _on_locale_changed(_new_locale: String) -> void:
	_apply_translations()


func _on_next_pressed() -> void:
	if _dialogue_index < DIALOGUE_KEYS.size() - 1:
		_dialogue_index += 1
		_update_dialogue_text()
		return

	GameSession.start_new_run()
