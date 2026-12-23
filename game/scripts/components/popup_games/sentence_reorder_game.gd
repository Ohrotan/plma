extends "res://scripts/components/popup_games/popup_minigame_base.gd"
## Popup mini-game: drag word buttons to restore the original sentence order.

const PopupDataLoaderScript := preload("res://scripts/game/popup_data_loader.gd")
const ReorderWordButtonScript := preload("res://scripts/components/reorder_word_button.gd")

var _sentence: String = ""
var _target_words: Array[String] = []
var _current_words: Array[String] = []
var _words_container: HFlowContainer


func get_game_id() -> String:
	return "sentence_reorder"


func get_hint_key() -> String:
	return "popup.word.hint"


func get_payload() -> Dictionary:
	return {"sentence": _sentence}


func setup(payload: Dictionary, rng: RandomNumberGenerator) -> void:
	custom_minimum_size = Vector2(560, 440)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL

	if _words_container == null:
		_words_container = HFlowContainer.new()
		_words_container.set_anchors_preset(Control.PRESET_CENTER)
		_words_container.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_words_container.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_words_container.add_theme_constant_override("h_separation", 12)
		_words_container.add_theme_constant_override("v_separation", 14)
		_words_container.alignment = FlowContainer.ALIGNMENT_CENTER
		add_child(_words_container)

	_sentence = str(payload.get("sentence", ""))
	if _sentence.is_empty():
		var sentences: Array[String] = PopupDataLoaderScript.load_sentences(LocaleService.get_locale())
		if not sentences.is_empty():
			_sentence = sentences[rng.randi_range(0, sentences.size() - 1)]

	_target_words.clear()
	_current_words.clear()
	for part in _sentence.split(" ", false):
		var token := part.strip_edges()
		if not token.is_empty():
			_target_words.append(token)

	_current_words = _target_words.duplicate()
	if _current_words.size() > 1:
		for _attempt in range(12):
			_shuffle_words(_current_words, rng)
			if not _is_order_correct():
				break

	_rebuild_buttons()


func _shuffle_words(arr: Array[String], rng: RandomNumberGenerator) -> void:
	for i in range(arr.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var tmp := arr[i]
		arr[i] = arr[j]
		arr[j] = tmp


func _rebuild_buttons() -> void:
	for child in _words_container.get_children():
		child.queue_free()

	for i in range(_current_words.size()):
		var btn := Button.new()
		btn.set_script(ReorderWordButtonScript)
		btn.slot_index = i
		btn.text = _current_words[i]
		btn.focus_mode = Control.FOCUS_NONE
		btn.custom_minimum_size = Vector2(110, 74)
		btn.add_theme_font_size_override("font_size", 30)

		var normal := StyleBoxFlat.new()
		normal.bg_color = Color(0.18, 0.21, 0.30, 1.0)
		normal.border_color = Color(0.45, 0.50, 0.66, 0.9)
		normal.set_border_width_all(2)
		normal.set_corner_radius_all(14)
		normal.content_margin_left = 18
		normal.content_margin_top = 12
		normal.content_margin_right = 18
		normal.content_margin_bottom = 12

		var hover := normal.duplicate() as StyleBoxFlat
		hover.bg_color = Color(0.24, 0.28, 0.40, 1.0)
		hover.border_color = Color(0.95, 0.84, 0.56, 1.0)

		btn.add_theme_stylebox_override("normal", normal)
		btn.add_theme_stylebox_override("hover", hover)
		btn.add_theme_stylebox_override("pressed", hover)
		btn.add_theme_stylebox_override("focus", hover)
		btn.add_theme_color_override("font_color", Color(0.96, 0.96, 0.98, 1.0))
		btn.word_dropped.connect(_on_word_dropped)

		_words_container.add_child(btn)


func _on_word_dropped(from_index: int, to_index: int) -> void:
	if from_index < 0 or from_index >= _current_words.size():
		return
	if to_index < 0 or to_index >= _current_words.size():
		return

	var temp := _current_words[from_index]
	_current_words[from_index] = _current_words[to_index]
	_current_words[to_index] = temp

	_rebuild_buttons()
	if _is_order_correct():
		completed.emit()


func _is_order_correct() -> bool:
	if _current_words.size() != _target_words.size():
		return false
	for i in range(_target_words.size()):
		if _current_words[i] != _target_words[i]:
			return false
	return true
