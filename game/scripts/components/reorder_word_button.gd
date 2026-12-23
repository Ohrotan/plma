extends Button
## Draggable word chip button used in the popup sentence reorder game.

signal word_dropped(from_index: int, to_index: int)

var slot_index: int = -1


func _get_drag_data(_at_position: Vector2) -> Variant:
	var preview := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.95, 0.84, 0.56, 0.95)
	style.set_corner_radius_all(12)
	style.content_margin_left = 18
	style.content_margin_top = 12
	style.content_margin_right = 18
	style.content_margin_bottom = 12
	preview.add_theme_stylebox_override("panel", style)

	var lbl := Label.new()
	lbl.text = text
	lbl.add_theme_font_size_override("font_size", 30)
	lbl.add_theme_color_override("font_color", Color(0.10, 0.11, 0.15, 1.0))
	preview.add_child(lbl)

	set_drag_preview(preview)
	return {
		"type": "reorder_word",
		"from_index": slot_index,
	}


func _can_drop_data(_at_position: Vector2, data: Variant) -> bool:
	if typeof(data) != TYPE_DICTIONARY:
		return false
	var dict := data as Dictionary
	return dict.get("type", "") == "reorder_word" and int(dict.get("from_index", -1)) != slot_index


func _drop_data(_at_position: Vector2, data: Variant) -> void:
	var dict := data as Dictionary
	var from_index := int(dict.get("from_index", -1))
	if from_index >= 0 and from_index != slot_index:
		word_dropped.emit(from_index, slot_index)
