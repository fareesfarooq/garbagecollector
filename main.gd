extends Node2D

const PLAYER = preload("res://Player.tscn")
const PORT = 25565
const WINNING_SCORE = 20

var player_scores = {}
var game_ended = false

@onready var multiplayer_ui = $UI/Multiplayer
@onready var ip_text = $UI/Multiplayer/VBoxContainer/LineEdit
@onready var host_button = $UI/Multiplayer/VBoxContainer/Host
@onready var join_button = $UI/Multiplayer/VBoxContainer/Join
@onready var status_label = $UI/Multiplayer/VBoxContainer/Status
@onready var score1_label = $UI/ScoreUI/Score1
@onready var score2_label = $UI/ScoreUI/Score2
@onready var victory_ui = $UI/VictoryScreen
@onready var victory_label = $UI/VictoryScreen/VBoxContainer/Winner
@onready var play_again_button = $UI/VictoryScreen/VBoxContainer/PlayAgain
@onready var score_sound = $ScoreSound

func _ready():
	victory_ui.hide()
	multiplayer.peer_connected.connect(_on_peer_connected)
	multiplayer.peer_disconnected.connect(_on_peer_disconnected)
	multiplayer.connected_to_server.connect(_on_connected_to_server)
	multiplayer.connection_failed.connect(_on_connection_failed)
	multiplayer.server_disconnected.connect(_on_menu_pressed)
	update_score_display()

func _exit_tree():
	# Free the port, otherwise hosting a second time fails
	if multiplayer.multiplayer_peer:
		multiplayer.multiplayer_peer.close()
	multiplayer.multiplayer_peer = null

func _unhandled_input(event):
	if event.is_action_pressed("ui_cancel"):
		_on_menu_pressed()

func _on_menu_pressed():
	get_tree().change_scene_to_file.call_deferred("res://menu.tscn")

func _on_host_pressed():
	var peer = ENetMultiplayerPeer.new()
	# One other player can join
	if peer.create_server(PORT, 1) != OK:
		status_label.text = "Could not host, is a game already running?"
		return
	multiplayer.multiplayer_peer = peer
	multiplayer_ui.hide()
	add_player(1)
	$TrashSpawner.start_spawning()

func _on_join_pressed():
	var address = ip_text.text.strip_edges()
	if address == "":
		address = "127.0.0.1"
	var peer = ENetMultiplayerPeer.new()
	if peer.create_client(address, PORT) != OK:
		status_label.text = "That is not a valid address"
		return
	multiplayer.multiplayer_peer = peer
	status_label.text = "Connecting..."
	set_lobby_enabled(false)

func set_lobby_enabled(enabled: bool):
	host_button.disabled = !enabled
	join_button.disabled = !enabled
	ip_text.editable = enabled

func _on_connected_to_server():
	multiplayer_ui.hide()

func _on_connection_failed():
	multiplayer.multiplayer_peer = null
	status_label.text = "Could not reach the host"
	set_lobby_enabled(true)

func _on_peer_connected(pid):
	if !multiplayer.is_server():
		return
	$TrashSpawner.send_trash_to_peer(pid)
	var host = get_node("1")
	if host.held_trash:
		host.rpc_id(pid, "sync_pickup_trash", str(host.held_trash.name))
	add_player(pid)
	if game_ended:
		rpc_id(pid, "show_victory_screen", get_leader())

func _on_peer_disconnected(pid):
	if multiplayer.is_server():
		remove_player(pid)

func add_player(pid):
	var player = PLAYER.instantiate()
	player.name = str(pid)
	add_child(player)
	player_scores[pid] = 0
	rpc("sync_scores", player_scores)

func remove_player(pid):
	var player = get_node_or_null(str(pid))
	if player:
		player.queue_free()
	player_scores.erase(pid)
	rpc("sync_scores", player_scores)

## Host only: every score change goes through here.
func add_points(pid: int, points: int):
	player_scores[pid] += points
	rpc("sync_scores", player_scores)
	if points > 0:
		rpc("play_score_sound")
	if player_scores[pid] >= WINNING_SCORE:
		$TrashSpawner.stop_spawning()
		rpc("show_victory_screen", pid)

@rpc("authority", "call_local", "reliable")
func sync_scores(scores: Dictionary):
	player_scores = scores.duplicate()
	update_score_display()

@rpc("authority", "call_local", "reliable")
func play_score_sound():
	score_sound.play()

@rpc("authority", "call_local", "reliable")
func show_victory_screen(winning_player_id: int):
	game_ended = true
	if player_scores.size() < 2:
		victory_label.text = "You win!"
	else:
		victory_label.text = "Player %d wins!" % get_player_number(winning_player_id)
	play_again_button.visible = multiplayer.is_server()
	victory_ui.show()

func _on_play_again_pressed():
	$TrashSpawner.rpc("clear_trash")
	for pid in player_scores:
		player_scores[pid] = 0
	rpc("restart_game")
	rpc("sync_scores", player_scores)
	$TrashSpawner.start_spawning()

@rpc("authority", "call_local", "reliable")
func restart_game():
	game_ended = false
	victory_ui.hide()
	for pid in player_scores:
		var player = get_node_or_null(str(pid))
		if player:
			player.held_trash = null

func get_leader() -> int:
	var leader = 1
	for pid in player_scores:
		if player_scores[pid] > player_scores[leader]:
			leader = pid
	return leader

# The host always has id 1 and is therefore player 1.
func get_player_number(player_id: int) -> int:
	return 1 if player_id == 1 else 2

func update_score_display():
	var player_ids = player_scores.keys()
	player_ids.sort()
	score1_label.visible = player_ids.size() >= 1
	score2_label.visible = player_ids.size() >= 2
	if score1_label.visible:
		score1_label.text = str(player_scores[player_ids[0]])
	if score2_label.visible:
		score2_label.text = str(player_scores[player_ids[1]])
