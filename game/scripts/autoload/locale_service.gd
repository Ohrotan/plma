extends Node
## Centralized localization (i18n) service.
##
## Loads key-value JSON files from res://data/locales/<locale>.json.
## Currently ships with Korean ("ko") only, and supports adding more locales
## (e.g. "en", "ja") later without changing screen scripts.

signal locale_changed(new_locale: String)

const LOCALES_DIR := "res://data/locales"
const DEFAULT_LOCALE := "ko"
const SUPPORTED_LOCALES: Array[String] = ["ko"]

var current_locale: String = DEFAULT_LOCALE
var _messages: Dictionary = {}
var _fallback_messages: Dictionary = {}


func _ready() -> void:
	_fallback_messages = _load_locale_dict(DEFAULT_LOCALE)
	set_locale(DEFAULT_LOCALE)


func get_supported_locales() -> Array[String]:
	return SUPPORTED_LOCALES.duplicate()


func get_locale() -> String:
	return current_locale


func set_locale(locale_code: String) -> bool:
	var target_locale := locale_code if SUPPORTED_LOCALES.has(locale_code) else DEFAULT_LOCALE
	var loaded := _load_locale_dict(target_locale)
	if loaded.is_empty():
		push_warning("LocaleService: Failed to load locale '%s'." % target_locale)
		return false

	current_locale = target_locale
	_messages = loaded
	TranslationServer.set_locale(current_locale)
	locale_changed.emit(current_locale)
	return true


func t(key: String, params: Dictionary = {}) -> String:
	var value: String = ""
	if _messages.has(key):
		value = str(_messages[key])
	elif _fallback_messages.has(key):
		value = str(_fallback_messages[key])
	else:
		value = key

	if not params.is_empty():
		value = value.format(params)
	return value


func has_key(key: String) -> bool:
	return _messages.has(key) or _fallback_messages.has(key)


func _load_locale_dict(locale_code: String) -> Dictionary:
	var path := "%s/%s.json" % [LOCALES_DIR, locale_code]
	if not FileAccess.file_exists(path):
		return {}

	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return {}

	var raw_text := file.get_as_text()
	file.close()

	var parsed: Variant = JSON.parse_string(raw_text)
	if typeof(parsed) != TYPE_DICTIONARY:
		push_warning("LocaleService: Invalid JSON dictionary in %s" % path)
		return {}

	return parsed as Dictionary
