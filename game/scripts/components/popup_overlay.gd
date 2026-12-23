extends Control
## Full-screen intrusive popup overlay for main mini-games.
## Supports an extensible registry of popup mini-games (POPUP_GAMES).
##
## To add a new popup mini-game later:
## 1. Create a script extending popup_minigame_base.gd
## 2. Add one entry to POPUP_GAMES below.

const GameRulesScript := preload("res://scripts/game/game_rules.gd")
const PopupDataLoaderScript := preload("res://scripts/game/popup_data_loader.gd")

const POPUP_GAMES: Dictionary = {
	"sentence_reorder": preload("res://scripts/components/popup_games/sentence_reorder_game.gd"),
	"alignment": preload("res://scripts/components/popup_games/alignment_game.gd"),
}

@onready var sticker_layer: Control = %StickerLayer
@onready var popup_root: Control = %PopupRoot
@onready var character_label: Label = %CharacterLabel
@onready var dialogue_label: Label = %DialogueLabel
@onready var hold_button: Button = %HoldButton
@onready var dev_pass_button: Button = %DevPassButton
@onready var hint_label: Label = %HintLabel
@onready var game_host: Control = %GameHost

var _rng := RandomNumberGenerator.new()
var _dialogues: Array[String] = []
var _current_dialogue: String = ""
var _current_game_id: String = ""
var _active_game: Control = null
var _active_deferred_sticker_id: int = -1

var _spawn_countdown: float = 0.0
var _is_scheduled: bool = false
var _is_popup_open: bool = false


func _ready() -> void:
	_rng.randomize()
	popup_root.visible = false

	hold_button.pressed.connect(_on_hold_pressed)
	dev_pass_button.pressed.connect(_on_dev_pass_pressed)
	LocaleService.locale_changed.connect(_on_locale_changed)
	GameSession.stickers_changed.connect(_on_stickers_changed)
	GameSession.open_popup_requested.connect(_on_open_popup_requested)
	GameSession.popup_schedule_stopped.connect(_on_popup_schedule_stopped)
	GameSession.open_deferred_popup_requested.connect(_on_open_deferred_popup_requested)
	GameSession.stage_failed_stay_current.connect(_on_stage_failed_stay_current)

	_load_data()
	_apply_translations()
	_render_stickers(GameSession.get_held_stickers())
	_schedule_next_popup()


func _process(delta: float) -> void:
	if not _is_scheduled or _is_popup_open:
		return
	if not GameSession.is_run_active or GameSession.is_crisis_active:
		return

	_spawn_countdown -= delta
	if _spawn_countdown <= 0.0:
		_is_scheduled = false
		_open_popup()


func _load_data() -> void:
	_dialogues = PopupDataLoaderScript.load_dialogues(LocaleService.get_locale())


func _apply_translations() -> void:
	character_label.text = LocaleService.t("intro.character_placeholder")
	hold_button.text = LocaleService.t("popup.hold_button")
	dev_pass_button.text = LocaleService.t("popup.dev_pass_button")
	if _active_game != null:
		hint_label.text = LocaleService.t(_active_game.get_hint_key())


func _schedule_next_popup() -> void:
	if GameSession.is_popup_schedule_stopped:
		_is_scheduled = false
		return
	_spawn_countdown = _rng.randf_range(
		GameRulesScript.get_popup_min_delay(),
		GameRulesScript.get_popup_max_delay()
	)
	_is_scheduled = true


func _pick_random_game_id() -> String:
	var keys := POPUP_GAMES.keys()
	if keys.is_empty():
		return ""
	return str(keys[_rng.randi_range(0, keys.size() - 1)])


func _open_popup(
	forced_dialogue: String = "",
	forced_game_id: String = "",
	forced_payload: Dictionary = {},
	deferred_sticker_id: int = -1
) -> void:
	if _is_popup_open or GameSession.is_crisis_active:
		return

	_is_popup_open = true
	_active_deferred_sticker_id = deferred_sticker_id
	GameSession.set_popup_open(true)

	if not forced_dialogue.is_empty():
		_current_dialogue = forced_dialogue
	elif _dialogues.is_empty():
		_current_dialogue = ""
	else:
		_current_dialogue = _dialogues[_rng.randi_range(0, _dialogues.size() - 1)]
	dialogue_label.text = _current_dialogue

	var target_game_id := forced_game_id
	if target_game_id.is_empty() or not POPUP_GAMES.has(target_game_id):
		target_game_id = _pick_random_game_id()

	_mount_popup_game(target_game_id, forced_payload)
	_align_below_overheat_bar()
	popup_root.visible = true


func _align_below_overheat_bar() -> void:
	var hud := get_parent().find_child("GameHud", true, false)
	if hud != null:
		var panel := hud.find_child("OverheatPanel", true, false) as Control
		if panel != null:
			var top_offset := panel.get_global_rect().end.y + 8.0
			popup_root.offset_top = maxf(0.0, top_offset - global_position.y)
			return
	popup_root.offset_top = 160.0


func _mount_popup_game(game_id: String, payload: Dictionary) -> void:
	for child in game_host.get_children():
		child.queue_free()
	_active_game = null
	_current_game_id = game_id

	if not POPUP_GAMES.has(game_id):
		return

	var script_res: Script = POPUP_GAMES[game_id]
	var instance := Control.new()
	instance.set_script(script_res)
	game_host.add_child(instance)
	instance.setup(payload, _rng)
	instance.completed.connect(_on_popup_game_completed)
	instance.hint_changed.connect(_on_popup_game_hint_changed)

	_active_game = instance
	hint_label.text = LocaleService.t(instance.get_hint_key())


func _close_popup(passed: bool) -> void:
	if not _is_popup_open:
		return

	if passed:
		if _active_deferred_sticker_id >= 0:
			GameSession.remove_held_sticker(_active_deferred_sticker_id)
		GameSession.apply_popup_solved_reward()

	_active_deferred_sticker_id = -1
	_is_popup_open = false
	popup_root.visible = false
	GameSession.set_popup_open(false)


func _render_stickers(stickers: Array) -> void:
	for child in sticker_layer.get_children():
		child.queue_free()

	var viewport_size := get_viewport_rect().size
	var sticker_number: int = 0
	for raw in stickers:
		if typeof(raw) != TYPE_DICTIONARY:
			continue
		sticker_number += 1
		var data := raw as Dictionary
		var sticker := PanelContainer.new()
		sticker.mouse_filter = Control.MOUSE_FILTER_IGNORE
		sticker.modulate = Color(1, 1, 1, 0.5)
		sticker.custom_minimum_size = Vector2(300, 120)
		sticker.size = Vector2(300, 120)

		var style := StyleBoxFlat.new()
		style.bg_color = Color(0.95, 0.84, 0.56, 1.0)
		style.border_color = Color(0.89, 0.31, 0.35, 1.0)
		style.set_border_width_all(3)
		style.set_corner_radius_all(16)
		style.content_margin_left = 16
		style.content_margin_top = 12
		style.content_margin_right = 16
		style.content_margin_bottom = 12
		sticker.add_theme_stylebox_override("panel", style)

		var vbox := VBoxContainer.new()
		vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
		sticker.add_child(vbox)

		var badge := Label.new()
		badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		badge.text = "[%s%d]" % [LocaleService.t("popup.sticker_title"), sticker_number]
		badge.add_theme_font_size_override("font_size", 18)
		badge.add_theme_color_override("font_color", Color(0.55, 0.14, 0.18, 1.0))
		vbox.add_child(badge)

		var text_lbl := Label.new()
		text_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		text_lbl.text = str(data.get("dialogue", ""))
		text_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		text_lbl.add_theme_font_size_override("font_size", 20)
		text_lbl.add_theme_color_override("font_color", Color(0.10, 0.11, 0.14, 1.0))
		vbox.add_child(text_lbl)

		var px := float(data.get("pos_x", 0.2)) * viewport_size.x
		var py := float(data.get("pos_y", 0.35)) * viewport_size.y
		sticker.position = Vector2(px, py)
		sticker_layer.add_child(sticker)


func _on_hold_pressed() -> void:
	if _active_deferred_sticker_id < 0:
		var payload: Dictionary = {}
		if _active_game != null:
			payload = _active_game.get_payload()
		GameSession.add_held_sticker(_current_dialogue, _current_game_id, payload)
	_close_popup(false)


func _on_dev_pass_pressed() -> void:
	_close_popup(true)


func _on_popup_game_completed() -> void:
	_close_popup(true)


func _on_popup_game_hint_changed(new_hint_text: String) -> void:
	hint_label.text = new_hint_text


func _on_open_popup_requested() -> void:
	_open_popup()


func _on_popup_schedule_stopped() -> void:
	_is_scheduled = false


func _on_open_deferred_popup_requested(sticker: Dictionary) -> void:
	if _is_popup_open or GameSession.is_crisis_active:
		return
	var sticker_id := int(sticker.get("id", -1))
	var dialogue := str(sticker.get("dialogue", ""))
	var game_id := str(sticker.get("game_id", "sentence_reorder"))
	var payload_variant: Variant = sticker.get("payload", {})
	var payload: Dictionary = payload_variant if typeof(payload_variant) == TYPE_DICTIONARY else {}
	_open_popup(dialogue, game_id, payload, sticker_id)


func _on_stickers_changed(stickers: Array) -> void:
	_render_stickers(stickers)


func _on_stage_failed_stay_current(_game_id: int) -> void:
	if not _is_popup_open:
		_schedule_next_popup()


func _on_locale_changed(_new_locale: String) -> void:
	_load_data()
	_apply_translations()
	_render_stickers(GameSession.get_held_stickers())
