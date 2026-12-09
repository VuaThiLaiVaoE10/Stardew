extends Node

signal locale_changed(locale: String)

const SETTINGS_PATH := "user://settings.cfg"
const DEFAULT_LOCALE := "zh_CN"
const SUPPORTED_LOCALES := ["zh_CN", "en", "vi"]

var current_locale := DEFAULT_LOCALE

func _ready() -> void:
	var settings := ConfigFile.new()
	var error := settings.load(SETTINGS_PATH)
	if error != OK and error != ERR_FILE_NOT_FOUND:
		push_error("Could not load language settings: %s" % error_string(error))
		_apply_locale(DEFAULT_LOCALE)
		return

	var saved_locale: String = settings.get_value("localization", "locale", DEFAULT_LOCALE)
	if not SUPPORTED_LOCALES.has(saved_locale):
		saved_locale = DEFAULT_LOCALE
	_apply_locale(saved_locale)

func set_locale(locale: String) -> bool:
	if not SUPPORTED_LOCALES.has(locale):
		push_error("Unsupported locale: %s" % locale)
		return false

	var settings := ConfigFile.new()
	var error := settings.load(SETTINGS_PATH)
	if error != OK and error != ERR_FILE_NOT_FOUND:
		push_error("Could not load language settings: %s" % error_string(error))
		return false

	settings.set_value("localization", "locale", locale)
	error = settings.save(SETTINGS_PATH)
	if error != OK:
		push_error("Could not save language settings: %s" % error_string(error))
		return false

	_apply_locale(locale)
	return true

func _apply_locale(locale: String) -> void:
	current_locale = locale
	TranslationServer.set_locale(locale)
	locale_changed.emit(locale)
