extends CanvasLayer

@onready var title: TextureRect = %Title
@onready var buttons: MarginContainer = %Buttons
@onready var create: TextureButton = %Create
@onready var load: TextureButton = %Load
@onready var coop: TextureButton = %Coop
@onready var exit: TextureButton = %Exit
@onready var language_selector: OptionButton = %LanguageSelector

const LANGUAGES := ["vi", "en"]
const LANGUAGE_LABELS := ["LANGUAGE_VIETNAMESE", "LANGUAGE_ENGLISH"]
const MENU_TITLE: Texture2D = preload("res://Art/StardewValley/loose_sprite/logo.png")
const MENU_ATLASES := {
	"vi": preload("res://Art/mini_games/menu_art_vi.png"),
	"en": preload("res://Art/mini_games/menu_art_en.png"),
}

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
	var atlas: Texture2D = MENU_ATLASES.get(LocaleManager.current_locale, MENU_ATLASES["vi"])
	title.texture = MENU_TITLE
	var menu_buttons: Array[TextureButton] = [create, load, coop, exit]
	for index in menu_buttons.size():
		var button := menu_buttons[index]
		var x := index * 74
		button.texture_normal = _atlas_region(atlas, Rect2(x, 1, 74, 57))
		button.texture_pressed = _atlas_region(atlas, Rect2(x, 0, 74, 58))
		button.texture_hover = _atlas_region(atlas, Rect2(x, 58, 74, 58))
	%LanguageLabel.text = tr("LANGUAGE_LABEL")
	for index in LANGUAGES.size():
		language_selector.set_item_text(index, tr(LANGUAGE_LABELS[index]))
	var selected_index := LANGUAGES.find(LocaleManager.current_locale)
	language_selector.select(maxi(selected_index, 0))

func _atlas_region(atlas: Texture2D, region: Rect2) -> AtlasTexture:
	var texture := AtlasTexture.new()
	texture.atlas = atlas
	texture.region = region
	return texture

func _on_language_selected(index: int) -> void:
	if not LocaleManager.set_locale(LANGUAGES[index]):
		_refresh_localized_text()

func _on_create_pressed() -> void:
	if not SceneManager.load_main_scene():
		return
	TimeSystem.reset_time()
	queue_free()


func _on_load_pressed() -> void:
	if not SaveManager.has_save():
		push_warning("No saved game exists.")
		return
	if not SceneManager.load_main_scene():
		return
	await get_tree().process_frame
	if not await SaveManager._load():
		var main_scene := get_tree().root.get_node_or_null("MainScene")
		if main_scene:
			main_scene.queue_free()
		return
	queue_free()

func _on_coop_pressed() -> void:
	pass # Replace with function body.


func _on_exit_pressed() -> void:
	get_tree().quit()
