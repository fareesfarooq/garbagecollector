extends CharacterBody2D

const PICK_SOUND = preload("res://Assets/swoosh_pick.mp3")
const DROP_SOUND = preload("res://Assets/swoosh_drop.mp3")
# Half the size of the visible character, used to keep it on the map
const BODY_MARGIN = Vector2(25, 35)
const FONT = preload("res://Assets/Gameplay.ttf")
const SHEET = preload("res://8 way animation/Small-8-Direction-Characters_by_AxulArt.png")
# Order of the directions in the sprite sheet
const DIRECTIONS = ["up", "top_right", "right", "down_right", "down", "down_left", "left", "top_left"]
const ORANGE_ROW = 216
const BLUE_ROW = 120

var speed = 150  # Movement speed
var held_trash: Node2D = null
var nearby_trash: Array[Node2D] = []
var nearby_dustbins: Array[Node2D] = []
var facing = "down"
var target_trash: Node2D = null
var key_hint: Label
var name_tag: Label

@onready var pickup_area = $PickupArea
@onready var anchor = $TrashAnchor
@onready var sprite = $AnimatedSprite2D

func _enter_tree():
	set_multiplayer_authority(int(str(name)))
	# Must happen before the first network update names an animation
	$AnimatedSprite2D.sprite_frames = build_frames(ORANGE_ROW if name == "1" else BLUE_ROW)

func _ready():
	# The host starts on the left, the player who joins next to them
	position = Vector2(300, 330) if name == "1" else Vector2(500, 330)
	sprite.play("idle_down")
	var shadow = Shadow.new()
	shadow.position = Vector2(0, 58)
	shadow.radius = Vector2(34, 10)
	add_child(shadow)
	move_child(shadow, 0)
	key_hint = make_label(30, Vector2(0, -96))
	key_hint.add_theme_stylebox_override("normal", make_key_style())
	key_hint.add_theme_color_override("font_color", Color(0.2, 0.27, 0.33))
	key_hint.hide()
	name_tag = make_label(26, Vector2(0, 88))
	name_tag.text = "P1" if name == "1" else "P2"
	name_tag.add_theme_color_override("font_color", Color(1, 0.45, 0.4) if name == "1" else Color(0.45, 0.75, 1))
	name_tag.add_theme_color_override("font_outline_color", Color(0.1, 0.1, 0.1))
	name_tag.add_theme_constant_override("outline_size", 10)
	pickup_area.area_entered.connect(_on_pickup_area_entered)
	pickup_area.area_exited.connect(_on_pickup_area_exited)
	$BinDetectArea.area_entered.connect(_on_bin_area_entered)
	$BinDetectArea.area_exited.connect(_on_bin_area_exited)

## Player 1 is the orange character, player 2 the blue one, like the scoreboard.
func build_frames(row: int) -> SpriteFrames:
	var frames = SpriteFrames.new()
	for column in DIRECTIONS.size():
		var step = func(index): 
			var atlas = AtlasTexture.new()
			atlas.atlas = SHEET
			atlas.region = Rect2(column * 16, row + index * 24, 16, 24)
			return atlas
		var walk = "walk_" + DIRECTIONS[column]
		var idle = "idle_" + DIRECTIONS[column]
		frames.add_animation(walk)
		frames.set_animation_speed(walk, 8)
		for index in [0, 1, 2, 1]:
			frames.add_frame(walk, step.call(index))
		frames.add_animation(idle)
		frames.add_frame(idle, step.call(1))
	return frames

func make_label(font_size: int, center: Vector2) -> Label:
	var label = Label.new()
	label.add_theme_font_override("font", FONT)
	label.add_theme_font_size_override("font_size", font_size)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.size = Vector2(56, 56)
	label.position = center - label.size / 2
	label.z_index = 2
	add_child(label)
	return label

func make_key_style() -> StyleBoxFlat:
	var style = StyleBoxFlat.new()
	style.bg_color = Color.WHITE
	style.border_color = Color(0.6, 0.85, 1)
	style.border_width_bottom = 8
	style.set_corner_radius_all(10)
	return style

func _process(_delta):
	name_tag.visible = get_parent().player_scores.size() > 1
	if !is_multiplayer_authority():
		return
	# Highlight what E would pick up, and show which key does something here
	var next_target = null
	if held_trash == null and not get_parent().game_ended:
		next_target = closest_trash()
	if next_target != target_trash:
		if is_instance_valid(target_trash):
			target_trash.highlighted = false
		target_trash = next_target
		if target_trash:
			target_trash.highlighted = true
	key_hint.text = "E" if target_trash else "F"
	key_hint.visible = target_trash != null or (held_trash != null and nearby_dustbins.size() > 0 and not get_parent().game_ended)

func _physics_process(_delta):
	if !is_multiplayer_authority():
		return

	var input_vector = Vector2.ZERO
	if not get_parent().game_ended:
		input_vector = Input.get_vector("move_left", "move_right", "move_up", "move_down")
	velocity = input_vector * speed
	move_and_slide()
	keep_on_map()
	update_animation(input_vector)

func _unhandled_input(event):
	if !is_multiplayer_authority() or get_parent().game_ended:
		return
	if event.is_action_pressed("interact") and held_trash == null:
		pickup_trash()
	elif event.is_action_pressed("drop"):
		drop_trash()

func keep_on_map():
	var view = get_viewport().get_canvas_transform().affine_inverse() * get_viewport_rect()
	global_position = global_position.clamp(view.position + BODY_MARGIN, view.end - BODY_MARGIN)

func update_animation(direction: Vector2):
	if direction == Vector2.ZERO:
		sprite.play("idle_" + facing)
		return
	var vertical = "top" if direction.y < 0 else "down"
	var horizontal = "right" if direction.x > 0 else "left"
	if direction.x != 0 and direction.y != 0:
		facing = "%s_%s" % [vertical, horizontal]
	elif direction.x != 0:
		facing = horizontal
	else:
		facing = "up" if direction.y < 0 else "down"
	sprite.play("walk_" + facing)

func play_sound(stream: AudioStream, pitch := 1.0):
	var audio = AudioStreamPlayer.new()
	audio.stream = stream
	audio.pitch_scale = pitch
	audio.finished.connect(audio.queue_free)
	add_child(audio)
	audio.play()

func closest(nodes: Array[Node2D]) -> Node2D:
	var best: Node2D = null
	for node in nodes:
		if best == null or global_position.distance_squared_to(node.global_position) < global_position.distance_squared_to(best.global_position):
			best = node
	return best

func closest_trash() -> Node2D:
	# Trash that hangs on a player is no longer a direct child of the main scene
	return closest(nearby_trash.filter(func(t): return t.get_parent() == get_parent()))

func pickup_trash():
	var trash = closest_trash()
	if trash:
		rpc_id(1, "request_pickup", str(trash.name))

func drop_trash():
	var bin = closest(nearby_dustbins)
	if held_trash and bin:
		rpc_id(1, "request_drop", bin.get_trash_type())

# The host decides who gets an item, so two players can't grab the same one.
@rpc("any_peer", "call_local", "reliable")
func request_pickup(trash_name: String):
	if !multiplayer.is_server() or multiplayer.get_remote_sender_id() != get_multiplayer_authority():
		return
	var trash = get_parent().get_node_or_null(trash_name)
	if get_parent().game_ended or held_trash or trash == null or not trash.is_in_group("Trash"):
		return
	rpc("sync_pickup_trash", trash_name)

@rpc("any_peer", "call_local", "reliable")
func request_drop(bin_type: String):
	if !multiplayer.is_server() or multiplayer.get_remote_sender_id() != get_multiplayer_authority():
		return
	if get_parent().game_ended or held_trash == null:
		return
	var correct = held_trash.trash_type == bin_type
	get_parent().rpc("show_drop", get_multiplayer_authority(), bin_type, correct, held_trash.get_item_name(), held_trash.trash_type)
	rpc("sync_drop_trash", correct)
	get_parent().add_points(get_multiplayer_authority(), 1 if correct else -1)

@rpc("any_peer", "call_local", "reliable")
func sync_pickup_trash(trash_name: String):
	if multiplayer.get_remote_sender_id() != 1:
		return
	var trash = get_parent().get_node_or_null(trash_name)
	if trash == null:
		return
	trash.get_parent().remove_child(trash)
	anchor.add_child(trash)
	trash.position = Vector2.ZERO
	held_trash = trash
	trash.pick_up()
	if is_multiplayer_authority():
		play_sound(PICK_SOUND)

@rpc("any_peer", "call_local", "reliable")
func sync_drop_trash(correct: bool):
	if multiplayer.get_remote_sender_id() != 1 or held_trash == null:
		return
	held_trash.queue_free()
	held_trash = null
	if is_multiplayer_authority():
		play_sound(DROP_SOUND, 1.0 if correct else 0.6)

func _on_pickup_area_entered(area):
	var trash = area.get_parent()
	if trash.is_in_group("Trash") and not nearby_trash.has(trash):
		nearby_trash.append(trash)

func _on_pickup_area_exited(area):
	nearby_trash.erase(area.get_parent())

func _on_bin_area_entered(area):
	if area.is_in_group("Dustbin"):
		nearby_dustbins.append(area)

func _on_bin_area_exited(area):
	nearby_dustbins.erase(area)
