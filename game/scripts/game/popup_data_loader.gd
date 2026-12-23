class_name PopupDataLoader
extends RefCounted
## Loads popup dialogue lines and sentence-reorder minigame data from JSON files.

const DIALOGUES_PATH := "res://data/popup/dialogues.json"
const SENTENCES_PATH := "res://data/popup/sentence_reorder.json"
const CRISIS_DIALOGUES_PATH := "res://data/popup/crisis_dialogues.json"


static func load_dialogues(locale: String = "ko") -> Array[String]:
	return _load_locale_string_list(DIALOGUES_PATH, locale)


static func load_sentences(locale: String = "ko") -> Array[String]:
	return _load_locale_string_list(SENTENCES_PATH, locale)


static func load_crisis_dialogues(locale: String = "ko") -> Array[String]:
	return _load_locale_string_list(CRISIS_DIALOGUES_PATH, locale)


static func _load_locale_string_list(path: String, locale: String) -> Array[String]:
	var result: Array[String] = []
	if not FileAccess.file_exists(path):
		push_error("PopupDataLoader: Data file not found -> %s" % path)
		return result

	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		push_error("PopupDataLoader: Failed to open -> %s" % path)
		return result

	var raw_text := file.get_as_text()
	file.close()

	var parsed: Variant = JSON.parse_string(raw_text)
	if typeof(parsed) != TYPE_DICTIONARY:
		push_error("PopupDataLoader: Invalid JSON dictionary in %s" % path)
		return result

	var dict := parsed as Dictionary
	var raw_list: Variant = dict.get(locale, dict.get("ko", []))
	if typeof(raw_list) != TYPE_ARRAY:
		return result

	for item in raw_list as Array:
		result.append(str(item))
	return result
