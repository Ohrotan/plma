extends Control

@onready var title_label: Label = %TitleLabel
@onready var start_button: Button = %StartButton


func _ready() -> void:
	LocaleService.locale_changed.connect(_on_locale_changed)
	start_button.pressed.connect(_on_start_pressed)
	_apply_translations()


func _apply_translations() -> void:
	title_label.text = LocaleService.t("title.game_name")
	start_button.text = LocaleService.t("title.start_button")


func _on_locale_changed(_new_locale: String) -> void:
	_apply_translations()


func _on_start_pressed() -> void:
	SceneRouter.go_to_intro()
