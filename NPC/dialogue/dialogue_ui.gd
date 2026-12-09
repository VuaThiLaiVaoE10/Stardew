extends Control

@onready var rich_text_label: RichTextLabel = $RichTextLabel
@onready var portaits: TextureRect = $Portaits
@onready var npc_name: Label = $NpcName

var dialogue_index = 0
var dialogue:Dialogue
var typing_tween:Tween
var current_content := ""

func _ready() -> void:
	var tween = get_tree().create_tween().set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_BACK)
	tween.tween_property(self,"global_position",Vector2(640,720),0.5)
	await tween.finished
	LocaleManager.locale_changed.connect(_refresh_current_line)
	dialogue_next()

func dialogue_next() -> void:
	if dialogue == null : return
	if dialogue_index >= dialogue.texts.size() : 
		var tween = get_tree().create_tween().set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_BACK)
		tween.tween_property(self,"global_position",Vector2(640,1120),0.3)
		await tween.finished
		queue_free()
		return
	
	current_content = dialogue.texts[dialogue_index]
	
	if typing_tween and typing_tween.is_running():
		typing_tween.kill()
		rich_text_label.text = tr(current_content)
		dialogue_index+=1
		
	npc_name.text = tr(dialogue.npc_name)
	portaits.texture = dialogue.protaits
	rich_text_label.text = ""
	
	typing_tween = get_tree().create_tween()

	for char in tr(current_content):
		typing_tween.tween_callback(func():rich_text_label.text+=char).set_delay(0.05)
	typing_tween.tween_callback(func():dialogue_index+=1)

func _refresh_current_line(_locale: String) -> void:
	if dialogue == null or current_content.is_empty():
		return
	npc_name.text = tr(dialogue.npc_name)
	if typing_tween and typing_tween.is_running():
		typing_tween.kill()
	rich_text_label.text = tr(current_content)

func _gui_input(event: InputEvent) -> void:
	if event.is_action_pressed("mouse_left"):
		dialogue_next()
