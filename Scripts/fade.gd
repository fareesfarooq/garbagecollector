extends CanvasLayer

## Short fade between scenes. Use Fade.to("res://scene.tscn").

var rect = ColorRect.new()
var busy = false

func _ready():
	layer = 100
	rect.color = Color(0, 0, 0, 0)
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(rect)

func to(scene: String):
	if busy:
		return
	busy = true
	rect.mouse_filter = Control.MOUSE_FILTER_STOP
	var out = create_tween()
	out.tween_property(rect, "color:a", 1.0, 0.15)
	await out.finished
	get_tree().change_scene_to_file(scene)
	await get_tree().process_frame
	var back = create_tween()
	back.tween_property(rect, "color:a", 0.0, 0.2)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	busy = false
