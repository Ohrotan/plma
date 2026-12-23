extends Node
## Shared gameplay session across all main mini-games (Sudoku, KenKen, Nonogram).
##
## Owns:
## - Persistent overheat value (0~100%) and derived PlayerState
## - Per-stage play timer (referenced from GameRules.STAGE_TIME_LIMIT_SECONDS)
## - Pass/fail tracking for each mini-game and random next-screen routing

signal overheat_changed(value: int, state: int)
signal state_changed(new_state: int)
signal max_overheat_reached()
signal timer_updated(remaining_seconds: float)
signal stage_failed_stay_current(game_id: int)
signal stickers_changed(stickers: Array)
signal open_popup_requested()
signal popup_schedule_stopped()
signal open_deferred_popup_requested(sticker: Dictionary)
signal crisis_started()
signal crisis_resumed()
signal run_completed()

enum PlayerState {
	CALM,
	WARMUP,
	OVERHEAT,
	CRISIS,
}

enum MiniGame {
	SUDOKU,
	KENKEN,
	NONOGRAM,
}

const GameRulesScript := preload("res://scripts/game/game_rules.gd")

const MINI_GAMES: Array[int] = [
	MiniGame.SUDOKU,
	MiniGame.KENKEN,
	MiniGame.NONOGRAM,
]

var overheat_value: int = 0
var current_state: PlayerState = PlayerState.CALM
var time_remaining: float = GameRulesScript.STAGE_TIME_LIMIT_SECONDS
var current_game: int = -1
var is_run_active: bool = false
var is_timer_running: bool = false
var is_timer_paused: bool = false
var is_popup_open: bool = false
var is_popup_schedule_stopped: bool = false
var is_crisis_active: bool = false
var held_stickers: Array[Dictionary] = []

var _overheat_elapsed: float = 0.0
var _cleared: Dictionary = {}
var _saved_game_states: Dictionary = {}
var _next_sticker_id: int = 1
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()
	_reset_progress()


func _process(delta: float) -> void:
	if not is_run_active or is_crisis_active:
		return

	# Shared overheat progression (persists across all mini-game transitions).
	# Each deferred popup speeds up overheat growth by DEFERRED_OVERHEAT_SPEED_BONUS_PER_ITEM.
	if overheat_value < GameRulesScript.OVERHEAT_MAX:
		var speed_multiplier := 1.0 + float(held_stickers.size()) * GameRulesScript.get_deferred_overheat_speed_bonus()
		var effective_interval := GameRulesScript.get_overheat_tick_interval() / maxf(0.01, speed_multiplier)
		_overheat_elapsed += delta
		while _overheat_elapsed >= effective_interval and overheat_value < GameRulesScript.OVERHEAT_MAX and not is_crisis_active:
			_overheat_elapsed -= effective_interval
			add_overheat(GameRulesScript.get_overheat_tick_amount())

	# Per-stage countdown timer.
	if is_timer_running and not is_timer_paused and not is_crisis_active:
		time_remaining = maxf(0.0, time_remaining - delta)
		timer_updated.emit(time_remaining)
		if time_remaining <= 0.0:
			fail_current_game()


func start_new_run() -> void:
	stop_stage_timer()
	_reset_progress()
	is_run_active = true
	current_game = MiniGame.SUDOKU
	_navigate_to_game(current_game)
	start_stage_timer()


func end_run_to_title() -> void:
	stop_stage_timer()
	is_run_active = false
	current_game = -1
	_reset_progress()
	SceneRouter.go_to_title()


func start_stage_timer() -> void:
	time_remaining = GameRulesScript.get_stage_time_limit()
	is_timer_paused = is_popup_open or is_crisis_active
	is_timer_running = true
	timer_updated.emit(time_remaining)


func stop_stage_timer() -> void:
	is_timer_running = false
	is_timer_paused = false


func pause_stage_timer() -> void:
	is_timer_paused = true


func resume_stage_timer() -> void:
	if not is_crisis_active and not is_popup_open:
		is_timer_paused = false


func set_popup_open(open: bool) -> void:
	is_popup_open = open
	if open:
		pause_stage_timer()
	else:
		resume_stage_timer()


func apply_popup_solved_reward() -> void:
	add_overheat(GameRulesScript.get_popup_solve_overheat_delta())


func apply_wrong_input_penalty() -> void:
	add_overheat(GameRulesScript.get_main_game_wrong_input_overheat_penalty())


func resume_from_crisis() -> void:
	if not is_crisis_active:
		return
	is_crisis_active = false
	_overheat_elapsed = 0.0
	set_overheat(GameRulesScript.get_crisis_resume_value())
	resume_stage_timer()
	crisis_resumed.emit()


func add_held_sticker(dialogue_text: String, game_id: String = "sentence_reorder", payload: Dictionary = {}) -> void:
	var sticker := {
		"id": _next_sticker_id,
		"game_id": game_id,
		"dialogue": dialogue_text,
		"payload": payload.duplicate(true),
		"pos_x": _rng.randf_range(0.08, 0.48),
		"pos_y": _rng.randf_range(0.24, 0.62),
	}
	_next_sticker_id += 1
	held_stickers.append(sticker)
	stickers_changed.emit(held_stickers)


func remove_held_sticker(sticker_id: int) -> void:
	for i in range(held_stickers.size()):
		if int(held_stickers[i].get("id", -1)) == sticker_id:
			held_stickers.remove_at(i)
			stickers_changed.emit(held_stickers)
			return


func request_open_popup() -> void:
	open_popup_requested.emit()


func stop_popup_schedule() -> void:
	if is_popup_schedule_stopped:
		return
	is_popup_schedule_stopped = true
	popup_schedule_stopped.emit()


func request_open_deferred_popup() -> void:
	if held_stickers.is_empty():
		return
	var index := _rng.randi_range(0, held_stickers.size() - 1)
	var sticker: Dictionary = held_stickers[index].duplicate(true)
	open_deferred_popup_requested.emit(sticker)


func get_held_stickers() -> Array[Dictionary]:
	return held_stickers


func save_game_state(game_id: int, state: Dictionary) -> void:
	_saved_game_states[game_id] = state.duplicate(true)


func load_game_state(game_id: int) -> Dictionary:
	if not _saved_game_states.has(game_id):
		return {}
	return (_saved_game_states[game_id] as Dictionary).duplicate(true)


func clear_game_state(game_id: int) -> void:
	_saved_game_states.erase(game_id)


func is_game_cleared(game_id: int) -> bool:
	return bool(_cleared.get(game_id, false))


func are_all_games_cleared() -> bool:
	for game_id in MINI_GAMES:
		if not is_game_cleared(game_id):
			return false
	return true


func pass_current_game() -> void:
	if not is_run_active or current_game < 0:
		return

	stop_stage_timer()
	_cleared[current_game] = true
	clear_game_state(current_game)

	if are_all_games_cleared():
		is_run_active = false
		run_completed.emit()
		SceneRouter.go_to_ending()
		return

	var next_game := _pick_random_unpassed_game(current_game)
	if next_game < 0:
		is_run_active = false
		run_completed.emit()
		SceneRouter.go_to_ending()
		return

	current_game = next_game
	is_popup_open = false
	_navigate_to_game(current_game)
	start_stage_timer()


func fail_current_game() -> void:
	if not is_run_active or current_game < 0:
		return

	stop_stage_timer()
	var next_game := _pick_random_unpassed_game(current_game)
	if next_game < 0:
		# Only the current game remains unpassed: stay on the current screen and restart the 10s timer.
		stage_failed_stay_current.emit(current_game)
		start_stage_timer()
		return

	current_game = next_game
	is_popup_open = false
	add_overheat(GameRulesScript.get_main_game_timeout_overheat_penalty())
	_navigate_to_game(current_game)
	start_stage_timer()


func set_overheat(value: int) -> void:
	var clamped := clampi(value, GameRulesScript.OVERHEAT_MIN, GameRulesScript.OVERHEAT_MAX)
	if clamped == overheat_value:
		return

	overheat_value = clamped
	var new_state := calculate_state(overheat_value)
	var state_did_change := new_state != current_state
	current_state = new_state

	if state_did_change:
		state_changed.emit(current_state)
	overheat_changed.emit(overheat_value, current_state)

	if overheat_value >= GameRulesScript.OVERHEAT_MAX and is_run_active and not is_crisis_active:
		is_crisis_active = true
		pause_stage_timer()
		max_overheat_reached.emit()
		crisis_started.emit()


func add_overheat(amount: int) -> void:
	set_overheat(overheat_value + amount)


func _reset_progress() -> void:
	_overheat_elapsed = 0.0
	overheat_value = GameRulesScript.OVERHEAT_MIN
	current_state = PlayerState.CALM
	time_remaining = GameRulesScript.STAGE_TIME_LIMIT_SECONDS
	is_timer_paused = false
	is_popup_open = false
	is_popup_schedule_stopped = false
	is_crisis_active = false
	held_stickers.clear()
	_saved_game_states.clear()
	_next_sticker_id = 1
	_cleared.clear()
	for game_id in MINI_GAMES:
		_cleared[game_id] = false
	overheat_changed.emit(overheat_value, current_state)
	timer_updated.emit(time_remaining)
	stickers_changed.emit(held_stickers)


func _pick_random_unpassed_game(exclude_game: int) -> int:
	var candidates: Array[int] = []
	for game_id in MINI_GAMES:
		if game_id == exclude_game:
			continue
		if not is_game_cleared(game_id):
			candidates.append(game_id)

	if candidates.is_empty():
		return -1
	var index := _rng.randi_range(0, candidates.size() - 1)
	return candidates[index]


func _navigate_to_game(game_id: int) -> void:
	match game_id:
		MiniGame.SUDOKU:
			SceneRouter.go_to_sudoku()
		MiniGame.KENKEN:
			SceneRouter.go_to_kenken()
		MiniGame.NONOGRAM:
			SceneRouter.go_to_nonogram()


static func calculate_state(value: int) -> PlayerState:
	var clamped := clampi(value, GameRulesScript.OVERHEAT_MIN, GameRulesScript.OVERHEAT_MAX)
	if clamped <= GameRulesScript.STATE_CALM_MAX:
		return PlayerState.CALM
	if clamped <= GameRulesScript.STATE_WARMUP_MAX:
		return PlayerState.WARMUP
	if clamped <= GameRulesScript.STATE_OVERHEAT_MAX:
		return PlayerState.OVERHEAT
	return PlayerState.CRISIS


static func get_state_locale_key(state: int) -> String:
	match state:
		PlayerState.CALM:
			return "game.state.calm"
		PlayerState.WARMUP:
			return "game.state.warmup"
		PlayerState.OVERHEAT:
			return "game.state.overheat"
		PlayerState.CRISIS:
			return "game.state.crisis"
	return "game.state.calm"


static func get_state_color(state: int) -> Color:
	match state:
		PlayerState.CALM:
			return Color(0.22, 0.74, 0.97, 1.0)
		PlayerState.WARMUP:
			return Color(0.98, 0.80, 0.08, 1.0)
		PlayerState.OVERHEAT:
			return Color(0.98, 0.57, 0.24, 1.0)
		PlayerState.CRISIS:
			return Color(0.94, 0.27, 0.27, 1.0)
	return Color(0.22, 0.74, 0.97, 1.0)


static func get_game_name_locale_key(game_id: int) -> String:
	match game_id:
		MiniGame.SUDOKU:
			return "game.name.sudoku"
		MiniGame.KENKEN:
			return "game.name.kenken"
		MiniGame.NONOGRAM:
			return "game.name.nonogram"
	return ""
