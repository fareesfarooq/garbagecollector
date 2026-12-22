extends CharacterBody2D

const PICK_SOUND = preload("res://Assets/swoosh_pick.mp3")
const DROP_SOUND = preload("res://Assets/swoosh_drop.mp3")
# Half the size of the visible character, used to keep it on the map
const BODY_MARGIN = Vector2(25, 35)

var speed = 150  # Movement speed
var held_trash: Node2D = null
var nearby_trash: Array[Node2D] = []
var nearby_dustbins: Array[Node2D] = []

@onready var pickup_area = $PickupArea
@onready var anchor = $TrashAnchor
@onready var sprite = $AnimatedSprite2D

func _enter_tree():
	set_multiplayer_authority(int(str(name)))

func _ready():
	# The host starts on the left, the player who joins next to them
	position = Vector2(300, 330) if name == "1" else Vector2(500, 330)
	pickup_area.area_entered.connect(_on_pickup_area_entered)
	pickup_area.area_exited.connect(_on_pickup_area_exited)
	$BinDetectArea.area_entered.connect(_on_bin_area_entered)
	$BinDetectArea.area_exited.connect(_on_bin_area_exited)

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
		sprite.play("idle")
		return
	var vertical = "top" if direction.y < 0 else "down"
	var horizontal = "right" if direction.x > 0 else "left"
	if direction.x != 0 and direction.y != 0:
		sprite.play("walk_%s_%s" % [vertical, horizontal])
	elif direction.x != 0:
		sprite.play("walk_" + horizontal)
	else:
		sprite.play("walk_up" if direction.y < 0 else "walk_down")

func play_sound(stream: AudioStream):
	var audio = AudioStreamPlayer.new()
	audio.stream = stream
	audio.finished.connect(audio.queue_free)
	add_child(audio)
	audio.play()

func closest(nodes: Array[Node2D]) -> Node2D:
	var best: Node2D = null
	for node in nodes:
		if best == null or global_position.distance_squared_to(node.global_position) < global_position.distance_squared_to(best.global_position):
			best = node
	return best

func pickup_trash():
	# Trash that hangs on a player is no longer a direct child of the main scene
	var trash = closest(nearby_trash.filter(func(t): return t.get_parent() == get_parent()))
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
	rpc("sync_drop_trash")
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
	if is_multiplayer_authority():
		play_sound(PICK_SOUND)

@rpc("any_peer", "call_local", "reliable")
func sync_drop_trash():
	if multiplayer.get_remote_sender_id() != 1 or held_trash == null:
		return
	held_trash.queue_free()
	held_trash = null
	if is_multiplayer_authority():
		play_sound(DROP_SOUND)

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
