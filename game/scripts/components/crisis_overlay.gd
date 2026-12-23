extends Control
## Shown when overheat hits 100%.
## 1) Displays a pure black screen for GameRules.get_crisis_blackout_seconds() (1.0s)
## 2) Reveals large character + random crisis dialogue + "이어서" button
## 3) Pressing "이어서" restores overheat to 70% and resumes the game.

const GameRulesScript := preload("res://scripts/game/game_rules.gd")
const PopupDataLoaderScript := preload("res://scripts/game/popup_data_loader.gd")

@onready var blackout_rect: ColorRect = %BlackoutRect
@onready var content_root: Control = %ContentRoot
@onready var character_label: Label = %CharacterLabel
@onready var dialogue_label: Label = %DialogueLabel
@onready var resume_button: Button = %ResumeButton

var _rng := RandomNumberGenerator.new()
var _dialogues: Array[String] = []
var _is_showing: bool = false


func _ready() -> void:
	_rng.randomize()
	visible = false
	blackout_rect.visible = false
	content_root.visible = false

	resume_button.pressed.connect(_on_resume_pressed)
	GameSession.crisis_started.connect(_on_crisis_started)
	LocaleService.locale_changed.connect(_on_locale_changed)

	_load_data()
	_apply_translations()

	if GameSession.is_crisis_active:
		_start_crisis_sequence()


func _load_data() -> void:
	_dialogues = PopupDataLoaderScript.load_crisis_dialogues(LocaleService.get_locale())


func _apply_translations() -> void:
	character_label.text = LocaleService.t("intro.character_placeholder")
	resume_button.text = LocaleService.t("crisis.resume_button")


func _on_crisis_started() -> void:
	_start_crisis_sequence()


func _start_crisis_sequence() -> void:
	if _is_showing:
		return
	_is_showing = true
	visible = true
	blackout_rect.visible = true
	content_root.visible = false

	if not _dialogues.is_empty():
		dialogue_label.text = _dialogues[_rng.randi_range(0, _dialogues.size() - 1)]
	else:
		dialogue_label.text = ""

	var delay := GameRulesScript.get_crisis_blackout_seconds()
	await get_tree().create_timer(delay).timeout

	if not is_inside_tree() or not _is_showing:
		return
	blackout_rect.visible = false
	content_root.visible = true


func _on_resume_pressed() -> void:
	_is_showing = false
	visible = false
	blackout_rect.visible = false
	content_root.visible = false
	GameSession.resume_from_crisis()


func _on_locale_changed(_new_locale: String) -> void:
	_load_data()
	_apply_translations()
