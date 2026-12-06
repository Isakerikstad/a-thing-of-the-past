# res://scenes/npc/npc.gd
class_name Npc
extends StaticBody2D
## A person you can talk to. Shows a teal "E" while the player faces them.

@export var npc_id: String = ""
@export var texture: Texture2D

@onready var _sprite: Sprite2D = $Sprite
@onready var _prompt: Label = $Prompt


func _ready() -> void:
	if texture != null:
		_sprite.texture = texture
	_prompt.hide()


func set_prompt_visible(on: bool) -> void:
	_prompt.visible = on


func interact() -> void:
	Events.dialogue_requested.emit(DataStore.get_npc_talk(npc_id))
