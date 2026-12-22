class_name TrashItem
extends Node2D

## Shared behaviour for all trash. The scripts for each waste type only list
## their art, names and category.

const GROUND_SCALE = 0.8  # Trash on the ground is a bit smaller than the source art
const HELD_SCALE = 1.0

var trash_type = ""
var textures: Array[Texture2D] = []
var item_names: Array[String] = []

var texture_index = 0
var held = false
var highlighted = false
var shadow: Shadow
var bob_time = randf() * TAU

@onready var sprite: Sprite2D = find_children("*", "Sprite2D", false)[0]

func _ready():
	sprite.texture = textures[texture_index]
	shadow = Shadow.new()
	shadow.position = sprite.position + Vector2(0, 46)
	shadow.radius = Vector2(36, 9)
	add_child(shadow)
	move_child(shadow, 0)
	# Pop in
	sprite.scale = Vector2.ZERO
	create_tween().tween_property(sprite, "scale", Vector2.ONE * GROUND_SCALE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func _process(delta):
	if held:
		return
	bob_time += delta * 2.5
	sprite.offset.y = sin(bob_time) * 4.0
	sprite.self_modulate = Color(1.25, 1.25, 1.25) if highlighted else Color.WHITE

func set_texture_index(index: int):
	texture_index = clampi(index, 0, textures.size() - 1)

func get_texture_size():
	return textures.size()

func get_item_name() -> String:
	return item_names[texture_index]

func pick_up():
	held = true
	highlighted = false
	shadow.hide()
	sprite.offset = Vector2.ZERO
	sprite.self_modulate = Color.WHITE
	create_tween().tween_property(sprite, "scale", Vector2.ONE * HELD_SCALE, 0.15)
