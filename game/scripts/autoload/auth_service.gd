extends Node
## Authentication abstraction layer for future login integration.
##
## Right now the game runs in guest mode automatically so players can enter
## immediately. When real authentication (Google Play Games, Apple Sign-In,
## Firebase, Supabase, email, etc.) is added later, implement the provider
## flow inside this service without modifying UI screens.

signal auth_state_changed(new_state: int)
signal auth_error(error_code: String, message: String)

enum AuthState {
	SIGNED_OUT,
	GUEST,
	AUTHENTICATING,
	AUTHENTICATED,
}

const SESSION_FILE_PATH := "user://auth_state.cfg"
const SECTION_SESSION := "session"
const KEY_GUEST_ID := "guest_id"

var state: AuthState = AuthState.SIGNED_OUT
var _current_user: Dictionary = {}
var _access_token: String = ""


func _ready() -> void:
	start_guest_session()


func get_state() -> AuthState:
	return state


func is_guest() -> bool:
	return state == AuthState.GUEST


func is_authenticated() -> bool:
	return state == AuthState.AUTHENTICATED


func get_current_user() -> Dictionary:
	return _current_user.duplicate(true)


func get_access_token() -> String:
	return _access_token


func start_guest_session() -> void:
	var guest_id := _load_or_create_guest_id()
	_current_user = {
		"id": guest_id,
		"display_name": "",
		"provider": "guest",
		"is_guest": true,
	}
	_access_token = ""
	_set_state(AuthState.GUEST)


## Placeholder for future external login providers (e.g. "google", "apple", "email").
func login_with_provider(provider_id: String, _credentials: Dictionary = {}) -> void:
	push_warning("AuthService: login_with_provider('%s') is not implemented yet." % provider_id)
	auth_error.emit("not_implemented", LocaleService.t("auth.error.not_implemented"))


## Placeholder for future session refresh/restore with a backend token.
func restore_session() -> bool:
	if _current_user.is_empty():
		start_guest_session()
		return false
	return is_authenticated()


func logout() -> void:
	_access_token = ""
	_current_user.clear()
	_set_state(AuthState.SIGNED_OUT)
	start_guest_session()


func _set_state(new_state: AuthState) -> void:
	if state == new_state:
		return
	state = new_state
	auth_state_changed.emit(state)


func _load_or_create_guest_id() -> String:
	var config := ConfigFile.new()
	if config.load(SESSION_FILE_PATH) == OK:
		var saved_id := str(config.get_value(SECTION_SESSION, KEY_GUEST_ID, ""))
		if not saved_id.is_empty():
			return saved_id

	var new_id := "guest_%d_%d" % [Time.get_unix_time_from_system(), randi()]
	config.set_value(SECTION_SESSION, KEY_GUEST_ID, new_id)
	config.save(SESSION_FILE_PATH)
	return new_id
