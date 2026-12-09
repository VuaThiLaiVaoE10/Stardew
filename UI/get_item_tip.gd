extends Control
## 拾取物品时的提示
@onready var nine_patch_rect: NinePatchRect = $NinePatchRect
@onready var nine_patch_rect_2: NinePatchRect = $NinePatchRect2
@onready var texture_rect: TextureRect = $TextureRect
@onready var label: Label = $Label

var player:Player
var current_item: Item

func _ready() -> void:
	initial()
	LocaleManager.locale_changed.connect(_refresh_item_text)
	#SceneManager.level_changed.connect(initial)
	
func initial() -> void:
	player = get_tree().get_first_node_in_group("Player")
	player.get_item.connect(on_get_item)
	hide()

func _process(delta: float) -> void:
	if visible:
		await get_tree().create_timer(1).timeout
		hide()
	
func on_get_item(item:Item) -> void:
	if item == null : return
	current_item = item
	show()
	texture_rect.texture = item.texture
	_refresh_item_text(LocaleManager.current_locale)

func _refresh_item_text(_locale: String) -> void:
	if current_item != null:
		label.text = tr(current_item.name)
