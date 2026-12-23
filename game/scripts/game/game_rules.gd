class_name GameRules
extends RefCounted
## Central game rules loader backed by res://data/game_rules.json.

const RULES_PATH := "res://data/game_rules.json"

const STAGE_TIME_LIMIT_SECONDS: float = 10.0
const POPUP_MIN_DELAY_SECONDS: float = 1.0
const POPUP_MAX_DELAY_SECONDS: float = 3.0

const OVERHEAT_MIN: int = 0
const OVERHEAT_MAX: int = 100
const OVERHEAT_TICK_INTERVAL_SECONDS: float = 3.0
const OVERHEAT_TICK_AMOUNT: int = 1

const STATE_CALM_MAX: int = 39
const STATE_WARMUP_MAX: int = 69
const STATE_OVERHEAT_MAX: int = 89

const POPUP_SOLVE_OVERHEAT_DELTA: int = -5
const DEFERRED_OVERHEAT_SPEED_BONUS_PER_ITEM: float = 0.10
const MAIN_GAME_TIMEOUT_OVERHEAT_PENALTY: int = 5
const MAIN_GAME_WRONG_INPUT_OVERHEAT_PENALTY: int = 5
const OVERHEAT_CRISIS_BLACKOUT_SECONDS: float = 1.0
const OVERHEAT_CRISIS_RESUME_VALUE: int = 70
const ALIGNMENT_TOLERANCE_DEGREES: float = 5.0

static var _cache: Dictionary = {}
static var _loaded: bool = false


static func _ensure_loaded() -> void:
	if _loaded:
		return
	_loaded = true
	if not FileAccess.file_exists(RULES_PATH):
		return
	var file := FileAccess.open(RULES_PATH, FileAccess.READ)
	if file == null:
		return
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	file.close()
	if typeof(parsed) == TYPE_DICTIONARY:
		_cache = parsed as Dictionary


static func get_float(key: String, default_value: float) -> float:
	_ensure_loaded()
	return float(_cache.get(key, default_value))


static func get_int(key: String, default_value: int) -> int:
	_ensure_loaded()
	return int(_cache.get(key, default_value))


static func get_stage_time_limit() -> float:
	return get_float("stage_time_limit_seconds", STAGE_TIME_LIMIT_SECONDS)


static func get_popup_min_delay() -> float:
	return get_float("popup_min_delay_seconds", POPUP_MIN_DELAY_SECONDS)


static func get_popup_max_delay() -> float:
	return get_float("popup_max_delay_seconds", POPUP_MAX_DELAY_SECONDS)


static func get_overheat_tick_interval() -> float:
	return get_float("overheat_tick_interval_seconds", OVERHEAT_TICK_INTERVAL_SECONDS)


static func get_overheat_tick_amount() -> int:
	return get_int("overheat_tick_amount", OVERHEAT_TICK_AMOUNT)


static func get_popup_solve_overheat_delta() -> int:
	return get_int("popup_solve_overheat_delta", POPUP_SOLVE_OVERHEAT_DELTA)


static func get_deferred_overheat_speed_bonus() -> float:
	return get_float("deferred_overheat_speed_bonus_per_item", DEFERRED_OVERHEAT_SPEED_BONUS_PER_ITEM)


static func get_main_game_timeout_overheat_penalty() -> int:
	return get_int("main_game_timeout_overheat_penalty", MAIN_GAME_TIMEOUT_OVERHEAT_PENALTY)


static func get_main_game_wrong_input_overheat_penalty() -> int:
	return get_int("main_game_wrong_input_overheat_penalty", MAIN_GAME_WRONG_INPUT_OVERHEAT_PENALTY)


static func get_crisis_blackout_seconds() -> float:
	return get_float("overheat_crisis_blackout_seconds", OVERHEAT_CRISIS_BLACKOUT_SECONDS)


static func get_crisis_resume_value() -> int:
	return get_int("overheat_crisis_resume_value", OVERHEAT_CRISIS_RESUME_VALUE)


static func get_alignment_tolerance_degrees() -> float:
	return get_float("alignment_tolerance_degrees", ALIGNMENT_TOLERANCE_DEGREES)
