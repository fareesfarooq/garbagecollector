extends Node2D

## Labels, shadows and feedback for the four bins.

const FONT = preload("res://Assets/Gameplay.ttf")
const NAMES = {"restmull": "REST", "plastic": "PLASTIC", "organic": "BIO", "paper": "PAPER"}

var bins = {}  # waste type -> bin sprite

func _ready():
	for bin in get_children():
		var type = bin.find_children("*", "Area2D", false)[0].get_trash_type()
		bins[type] = bin
		var shadow = Shadow.new()
		shadow.position = bin.position + Vector2(0, 46)
		shadow.radius = Vector2(48, 12)
		add_child(shadow)
		move_child(shadow, 0)
		add_text(NAMES[type], bin.position + Vector2(0, 76), 24, Color.WHITE)

func add_text(text: String, center: Vector2, font_size: int, color: Color) -> Label:
	var label = Label.new()
	label.text = text
	label.add_theme_font_override("font", FONT)
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_outline_color", Color(0.1, 0.1, 0.1))
	label.add_theme_constant_override("outline_size", 10)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.size = Vector2(220, 40)
	label.position = center - label.size / 2
	add_child(label)
	return label

func react(type: String, correct: bool):
	var bin: Node2D = bins[type]
	var home = bin.get_meta("home", bin.position)
	bin.set_meta("home", home)
	var tween = create_tween()
	if correct:
		tween.tween_property(bin, "position", home + Vector2(0, -16), 0.08)
		tween.tween_property(bin, "position", home, 0.25).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	else:
		for offset in [-10, 10, -6, 6, 0]:
			tween.tween_property(bin, "position", home + Vector2(offset, 0), 0.05)

	var points = add_text("+1" if correct else "-1", home + Vector2(76, -10), 44, Color(0.55, 1, 0.3) if correct else Color(1, 0.35, 0.3))
	points.z_index = 5
	var rise = create_tween().set_parallel()
	rise.tween_property(points, "position:y", points.position.y - 34, 0.9)
	rise.tween_property(points, "modulate:a", 0.0, 0.4).set_delay(0.5)
	rise.chain().tween_callback(points.queue_free)
