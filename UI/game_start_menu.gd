extends CanvasLayer

@onready var title: Label = %Title
@onready var buttons: MarginContainer = %Buttons
@onready var create: Button = %Create
@onready var load: Button = %Load
@onready var coop: Button = %Coop
@onready var exit: Button = %Exit
@onready var language_selector: OptionButton = %LanguageSelector

const LANGUAGES := ["zh_CN", "en", "vi"]
const LANGUAGE_LABELS := ["LANGUAGE_CHINESE", "LANGUAGE_ENGLISH", "LANGUAGE_VIETNAMESE"]

@export var bg_music1:AudioStream

func _ready() -> void:
	var tween = create_tween().set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_BOUNCE)
	tween.tween_property(title,"global_position",Vector2(342,90),0.5)
	tween.set_parallel()
	tween.tween_property(buttons,"global_position",Vector2(408,440),0.5)
	create.pressed.connect(_on_create_pressed)
	load.pressed.connect(_on_load_pressed)
	coop.pressed.connect(_on_coop_pressed)
	exit.pressed.connect(_on_exit_pressed)
	for index in LANGUAGES.size():
		language_selector.add_item(tr(LANGUAGE_LABELS[index]), index)
	language_selector.item_selected.connect(_on_language_selected)
	LocaleManager.locale_changed.connect(_refresh_localized_text)
	_refresh_localized_text()
	AudioManager.play_music(bg_music1)

func _refresh_localized_text(_locale: String = "") -> void:
	title.text = tr("GAME_TITLE")
	create.text = tr("MENU_NEW_GAME")
	load.text = tr("MENU_LOAD")
	coop.text = tr("MENU_COOP")
	exit.text = tr("MENU_EXIT")
	%LanguageLabel.text = tr("LANGUAGE_LABEL")
	for index in LANGUAGES.size():
		language_selector.set_item_text(index, tr(LANGUAGE_LABELS[index]))
	var selected_index := LANGUAGES.find(LocaleManager.current_locale)
	language_selector.select(maxi(selected_index, 0))

func _on_language_selected(index: int) -> void:
	if not LocaleManager.set_locale(LANGUAGES[index]):
		_refresh_localized_text()

func _on_create_pressed() -> void:
	pass # Replace with function body.


func _on_load_pressed() -> void:
	SceneManager.load_main_scene()
	queue_free()

func _on_coop_pressed() -> void:
	pass # Replace with function body.


func _on_exit_pressed() -> void:
	get_tree().quit()
