extends VBoxContainer
## Reusable top HUD for all main mini-games:
## - Shared overheat gauge (0~100%) and player state badge
## - Play countdown timer (from GameRules.STAGE_TIME_LIMIT_SECONDS)
## - "미룬거 끝내기" button under the timer to open a deferred popup at random
## - Small dev buttons ("dev 팝업게임", "dev 팝업멈추기", "dev 과열", "dev 게임 통과", "dev 시간 초과") on the bottom-right under the gauge

@onready var overheat_title_label: Label = %OverheatTitleLabel
@onready var game_name_label: Label = %GameNameLabel
@onready var state_badge_label: Label = %StateBadgeLabel
@onready var overheat_percent_label: Label = %OverheatPercentLabel
@onready var overheat_bar: ProgressBar = %OverheatBar
@onready var timer_label: Label = %TimerLabel
@onready var resolve_deferred_button: Button = %ResolveDeferredButton
@onready var dev_popup_button: Button = %DevPopupButton
@onready var dev_popup_stop_button: Button = %DevPopupStopButton
@onready var dev_overheat_button: Button = %DevOverheatButton
@onready var dev_pass_button: Button = %DevPassButton
@onready var dev_timeout_button: Button = %DevTimeoutButton

var _bar_fill_style: StyleBoxFlat


func _ready() -> void:
	_setup_progress_bar_style()
	LocaleService.locale_changed.connect(_on_locale_changed)
	GameSession.overheat_changed.connect(_on_overheat_changed)
	GameSession.timer_updated.connect(_on_timer_updated)
	GameSession.stickers_changed.connect(_on_stickers_changed)
	resolve_deferred_button.pressed.connect(_on_resolve_deferred_pressed)
	dev_popup_button.pressed.connect(_on_dev_popup_pressed)
	dev_popup_stop_button.pressed.connect(_on_dev_popup_stop_pressed)
	dev_overheat_button.pressed.connect(_on_dev_overheat_pressed)
	dev_pass_button.pressed.connect(_on_dev_pass_pressed)
	dev_timeout_button.pressed.connect(_on_dev_timeout_pressed)

	_apply_translations()
	_update_overheat_ui(GameSession.overheat_value, GameSession.current_state)
	_update_timer_ui(GameSession.time_remaining)
	_update_deferred_button(GameSession.get_held_stickers())


func _setup_progress_bar_style() -> void:
	var bg_style := StyleBoxFlat.new()
	bg_style.bg_color = Color(0.14, 0.16, 0.22, 1.0)
	bg_style.set_corner_radius_all(12)
	overheat_bar.add_theme_stylebox_override("background", bg_style)

	_bar_fill_style = StyleBoxFlat.new()
	_bar_fill_style.bg_color = GameSession.get_state_color(GameSession.current_state)
	_bar_fill_style.set_corner_radius_all(12)
	overheat_bar.add_theme_stylebox_override("fill", _bar_fill_style)


func _apply_translations() -> void:
	overheat_title_label.text = LocaleService.t("game.overheat.label")
	var name_key := GameSession.get_game_name_locale_key(GameSession.current_game)
	game_name_label.text = "" if name_key.is_empty() else LocaleService.t(name_key)
	resolve_deferred_button.text = LocaleService.t("game.deferred.resolve_button")
	dev_popup_button.text = LocaleService.t("game.dev.popup_button")
	dev_popup_stop_button.text = LocaleService.t("game.dev.popup_stop_button")
	dev_overheat_button.text = LocaleService.t("game.dev.overheat_button")
	dev_pass_button.text = LocaleService.t("game.dev.pass_button")
	dev_timeout_button.text = LocaleService.t("game.dev.timeout_button")
	_update_overheat_ui(GameSession.overheat_value, GameSession.current_state)
	_update_timer_ui(GameSession.time_remaining)
	_update_deferred_button(GameSession.get_held_stickers())


func _update_overheat_ui(value: int, state: int) -> void:
	overheat_bar.value = value
	overheat_percent_label.text = "%d%%" % value

	var state_color: Color = GameSession.get_state_color(state)
	var state_key: String = GameSession.get_state_locale_key(state)
	state_badge_label.text = LocaleService.t(state_key)
	state_badge_label.add_theme_color_override("font_color", state_color)

	if _bar_fill_style != null:
		_bar_fill_style.bg_color = state_color


func _update_timer_ui(remaining: float) -> void:
	var sec_text := "%.1f" % maxf(0.0, remaining)
	timer_label.text = LocaleService.t("game.timer.format", {"sec": sec_text})
	if remaining <= 3.0:
		timer_label.add_theme_color_override("font_color", Color(0.98, 0.42, 0.42, 1.0))
	else:
		timer_label.add_theme_color_override("font_color", Color(0.95, 0.84, 0.56, 1.0))


func _update_deferred_button(stickers: Array) -> void:
	resolve_deferred_button.disabled = stickers.is_empty()


func _on_locale_changed(_new_locale: String) -> void:
	_apply_translations()


func _on_overheat_changed(value: int, state: int) -> void:
	_update_overheat_ui(value, state)


func _on_timer_updated(remaining: float) -> void:
	_update_timer_ui(remaining)


func _on_stickers_changed(stickers: Array) -> void:
	_update_deferred_button(stickers)


func _on_resolve_deferred_pressed() -> void:
	GameSession.request_open_deferred_popup()


func _on_dev_popup_pressed() -> void:
	GameSession.request_open_popup()


func _on_dev_popup_stop_pressed() -> void:
	GameSession.stop_popup_schedule()


func _on_dev_overheat_pressed() -> void:
	GameSession.add_overheat(5)


func _on_dev_pass_pressed() -> void:
	GameSession.pass_current_game()


func _on_dev_timeout_pressed() -> void:
	GameSession.fail_current_game()
