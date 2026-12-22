extends Node2D

## Spawns trash on the host and mirrors it to the other player.

@export var paper_trash_scene = preload("res://PaperTrash.tscn")
@export var plastic_trash_scene = preload("res://PlasticTrash.tscn")
@export var organic_trash_scene = preload("res://OrganicTrash.tscn")
@export var restmull_trash_scene = preload("res://restmull_trash.tscn")
@export var spawn_interval: float = 2.0  # seconds
@export var max_trash_items: int = 10  # Maximum trash items on the ground or in hand
## Where trash may appear, below the row of bins and inside the visible map.
@export var spawn_area := Rect2(50, 180, 1200, 480)
## Kept free because the scoreboard covers it.
@export var scoreboard_area := Rect2(820, 0, 340, 200)
@export var min_distance := 130.0  # Keeps items from piling on top of each other

var trash_scenes = []
var trash_id_counter = 0  # For unique trash naming
var spawn_timer: Timer

func _ready():
	trash_scenes = [paper_trash_scene, plastic_trash_scene, organic_trash_scene, restmull_trash_scene]
	spawn_timer = Timer.new()
	spawn_timer.wait_time = spawn_interval
	spawn_timer.timeout.connect(spawn_random_trash)
	add_child(spawn_timer)

func start_spawning():
	spawn_random_trash()
	spawn_timer.start()

func stop_spawning():
	spawn_timer.stop()

## All trash in the game, including items a player is carrying.
func get_active_trash() -> Array:
	return get_tree().get_nodes_in_group("Trash").filter(
		func(trash): return not trash.is_queued_for_deletion())

func spawn_random_trash():
	var active = get_active_trash()
	if active.size() >= max_trash_items:
		return

	var scene_index = randi() % trash_scenes.size()
	var temp_instance = trash_scenes[scene_index].instantiate()
	var texture_index = randi() % temp_instance.get_texture_size()
	temp_instance.free()

	trash_id_counter += 1
	rpc("rpc_spawn_trash", scene_index, pick_position(active), texture_index, "Trash" + str(trash_id_counter))

func pick_position(active: Array) -> Vector2:
	var pos := Vector2.ZERO
	for attempt in 20:
		pos = spawn_area.position + Vector2(randf(), randf()) * spawn_area.size
		if scoreboard_area.has_point(pos):
			continue
		if active.all(func(trash): return trash.position.distance_to(pos) >= min_distance):
			break
	return pos

@rpc("authority", "call_local", "reliable")
func rpc_spawn_trash(scene_index: int, pos: Vector2, texture_index: int, trash_id: String):
	var instance = trash_scenes[scene_index].instantiate()
	instance.name = trash_id
	instance.position = pos
	instance.set_texture_index(texture_index)
	instance.set_meta("spawn_args", [scene_index, pos, texture_index, trash_id])
	get_parent().add_child(instance)

## Brings a player who joins mid-game up to date.
func send_trash_to_peer(peer_id: int):
	for trash in get_active_trash():
		var args = trash.get_meta("spawn_args")
		rpc_id(peer_id, "rpc_spawn_trash", args[0], args[1], args[2], args[3])

@rpc("authority", "call_local", "reliable")
func clear_trash():
	for trash in get_active_trash():
		trash.queue_free()
