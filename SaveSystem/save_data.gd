extends Resource
class_name SaveData

@export var nodes:Array[PackedScene] = [] #Placeable，Crops类作为子节点添加的物品存档
@export var player_inventory:InventorySystem
@export var box_inventory:InventorySystem #箱子应该有一个唯一标识
@export var has_game_state: bool = false
@export var game_time: float = 0.0
@export var player_position: Vector2 = Vector2.ZERO
@export var current_level: String = "Farm"
@export var level_states: Dictionary = {}
#还有tilemap类存档
