extends Node2D

const PLAYER = preload("res://Player.tscn")
const PORT = 25565
const WINNING_SCORE = 20
const BIN_NAMES = {"restmull": "black", "plastic": "yellow", "organic": "green", "paper": "blue"}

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
@onready var toast = $UI/Toast
@onready var address_label = $UI/Address
@onready var confetti = $UI/Confetti

var toast_tween: Tween

func _ready():
	victory_ui.hide()
	toast.modulate.a = 0.0
	address_label.hide()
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
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()

func _unhandled_input(event):
	if event.is_action_pressed("ui_cancel"):
		_on_menu_pressed()

func _on_menu_pressed():
	Fade.to("res://menu.tscn")

func _on_host_pressed():
	var peer = ENetMultiplayerPeer.new()
	# One other player can join
	if peer.create_server(PORT, 1) != OK:
		status_label.text = "Could not host, is a game already running?"
		return
	multiplayer.multiplayer_peer = peer
	multiplayer_ui.hide()
	add_player(1)
	var address = get_local_address()
	address_label.text = "A friend can join: " + address if address else ""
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

## The address the other player has to type in.
func get_local_address() -> String:
	for address in IP.get_local_addresses():
		if address.begins_with("192.168.") or address.begins_with("10."):
			return address
		if address.begins_with("172.") and int(address.get_slice(".", 1)) in range(16, 32):
			return address
	return ""

func set_lobby_enabled(enabled: bool):
	host_button.disabled = !enabled
	join_button.disabled = !enabled
	ip_text.editable = enabled

func _on_connected_to_server():
	multiplayer_ui.hide()

func _on_connection_failed():
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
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

## Shows everyone what happened at a bin, and tells the player where a wrongly
## sorted item belongs.
@rpc("any_peer", "call_local", "reliable")
func show_drop(pid: int, bin_type: String, correct: bool, item_name: String, trash_type: String):
	if multiplayer.get_remote_sender_id() != 1:
		return
	$TrashCanContainer.react(bin_type, correct)
	if not correct and pid == multiplayer.get_unique_id():
		show_toast("%s goes in the %s bin" % [item_name, BIN_NAMES[trash_type]])

func show_toast(text: String):
	toast.text = text
	if toast_tween:
		toast_tween.kill()
	toast_tween = create_tween()
	toast_tween.tween_property(toast, "modulate:a", 1.0, 0.15)
	toast_tween.tween_interval(2.5)
	toast_tween.tween_property(toast, "modulate:a", 0.0, 0.4)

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
	victory_ui.pivot_offset = victory_ui.size / 2
	victory_ui.scale = Vector2.ONE * 0.6
	create_tween().tween_property(victory_ui, "scale", Vector2.ONE, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	confetti.restart()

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
	address_label.visible = multiplayer.is_server() and player_ids.size() == 1
	if score1_label.visible:
		set_score(score1_label, player_scores[player_ids[0]])
	if score2_label.visible:
		set_score(score2_label, player_scores[player_ids[1]])

func set_score(label: Label, score: int):
	if label.text == str(score):
		return
	label.text = str(score)
	label.pivot_offset = label.size / 2
	label.scale = Vector2.ONE * 1.35
	create_tween().tween_property(label, "scale", Vector2.ONE, 0.25)
