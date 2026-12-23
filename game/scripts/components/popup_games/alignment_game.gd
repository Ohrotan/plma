extends "res://scripts/components/popup_games/popup_minigame_base.gd"
## Popup mini-game: "비대칭교정" (Alignment Correction).
## Drag to rotate the crooked rectangle until it aligns horizontally/vertically
## within GameRules.get_alignment_tolerance_degrees() (default 5°), then release.

const GameRulesScript := preload("res://scripts/game/game_rules.gd")

const RECT_SIZE := Vector2(300, 200)
const COLOR_GUIDE := Color(0.45, 0.50, 0.65, 0.35)
const COLOR_RECT_NORMAL_FILL := Color(0.20, 0.24, 0.34, 1.0)
const COLOR_RECT_NORMAL_BORDER := Color(0.95, 0.84, 0.56, 0.95)
const COLOR_RECT_ALIGNED_FILL := Color(0.16, 0.36, 0.24, 1.0)
const COLOR_RECT_ALIGNED_BORDER := Color(0.32, 0.86, 0.52, 1.0)

var _angle_degrees: float = 0.0
var _tolerance_degrees: float = 5.0
var _is_dragging: bool = false
var _drag_start_pointer_angle: float = 0.0
var _drag_start_rect_angle: float = 0.0
var _is_completed: bool = false
var _angle_label: Label


func get_game_id() -> String:
	return "alignment"


func get_hint_key() -> String:
	return "popup.alignment.hint"


func get_payload() -> Dictionary:
	return {"angle_degrees": _angle_degrees}


func setup(payload: Dictionary, rng: RandomNumberGenerator) -> void:
	custom_minimum_size = Vector2(560, 440)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	mouse_filter = Control.MOUSE_FILTER_STOP
	_tolerance_degrees = GameRulesScript.get_alignment_tolerance_degrees()
	_is_completed = false
	_is_dragging = false

	if payload.has("angle_degrees"):
		_angle_degrees = float(payload["angle_degrees"])
	else:
		var mag := rng.randf_range(18.0, 42.0)
		var sign_val := -1.0 if rng.randi_range(0, 1) == 0 else 1.0
		_angle_degrees = mag * sign_val

	if _angle_label == null:
		_angle_label = Label.new()
		_angle_label.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
		_angle_label.offset_top = -44
		_angle_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_angle_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_angle_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_angle_label.add_theme_font_size_override("font_size", 24)
		add_child(_angle_label)

	_update_status_visuals()
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if _is_completed:
		return

	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed:
				_begin_drag(mb.position)
			else:
				_end_drag()
	elif event is InputEventMouseMotion and _is_dragging:
		var mm := event as InputEventMouseMotion
		_update_drag(mm.position)
	elif event is InputEventScreenTouch:
		var st := event as InputEventScreenTouch
		if st.pressed:
			_begin_drag(st.position)
		else:
			_end_drag()
	elif event is InputEventScreenDrag and _is_dragging:
		var sd := event as InputEventScreenDrag
		_update_drag(sd.position)


func _begin_drag(pos: Vector2) -> void:
	_is_dragging = true
	var center := size * 0.5
	_drag_start_pointer_angle = (pos - center).angle()
	_drag_start_rect_angle = _angle_degrees


func _update_drag(pos: Vector2) -> void:
	var center := size * 0.5
	var current_pointer_angle := (pos - center).angle()
	var delta_deg := rad_to_deg(current_pointer_angle - _drag_start_pointer_angle)
	_angle_degrees = _drag_start_rect_angle + delta_deg
	_update_status_visuals()
	queue_redraw()


func _end_drag() -> void:
	if not _is_dragging:
		return
	_is_dragging = false

	if _is_aligned():
		# Snap cleanly to nearest 90° and complete!
		_angle_degrees = round(_angle_degrees / 90.0) * 90.0
		_is_completed = true
		queue_redraw()
		completed.emit()
	else:
		_update_status_visuals()
		queue_redraw()


func _get_alignment_error() -> float:
	return absf(wrapf(_angle_degrees, -45.0, 45.0))


func _is_aligned() -> bool:
	return _get_alignment_error() <= _tolerance_degrees


func _update_status_visuals() -> void:
	var err := _get_alignment_error()
	if _is_aligned():
		if _angle_label != null:
			_angle_label.text = LocaleService.t("popup.alignment.aligned")
			_angle_label.add_theme_color_override("font_color", COLOR_RECT_ALIGNED_BORDER)
		hint_changed.emit(LocaleService.t("popup.alignment.aligned"))
	else:
		if _angle_label != null:
			_angle_label.text = "%.1f°" % err
			_angle_label.add_theme_color_override("font_color", Color(0.85, 0.88, 0.94, 1.0))
		hint_changed.emit(LocaleService.t(get_hint_key()))


func _draw() -> void:
	var center := size * 0.5
	var guide_half := minf(size.x, size.y) * 0.44

	# Subtle horizontal/vertical crosshair guide lines
	draw_line(center + Vector2(-guide_half, 0), center + Vector2(guide_half, 0), COLOR_GUIDE, 2.0)
	draw_line(center + Vector2(0, -guide_half), center + Vector2(0, guide_half), COLOR_GUIDE, 2.0)

	var aligned := _is_aligned()
	var fill_color := COLOR_RECT_ALIGNED_FILL if aligned else COLOR_RECT_NORMAL_FILL
	var border_color := COLOR_RECT_ALIGNED_BORDER if aligned else COLOR_RECT_NORMAL_BORDER

	draw_set_transform(center, deg_to_rad(_angle_degrees), Vector2.ONE)
	var rect := Rect2(-RECT_SIZE * 0.5, RECT_SIZE)
	draw_rect(rect, fill_color, true)
	draw_rect(rect, border_color, false, 6.0)
	# Small inner dot marking top orientation
	draw_circle(Vector2(0, -RECT_SIZE.y * 0.5 + 24), 8.0, border_color)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
