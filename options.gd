extends Control

const RESOLUTIONS = [Vector2i(1920, 1080), Vector2i(1280, 720), Vector2i(800, 600)]

@onready var volume = $MarginContainer/VBoxContainer/Volume
@onready var resolution = $MarginContainer/VBoxContainer/Resolution

func _ready():
	# Show the current settings instead of the defaults
	volume.set_value_no_signal(db_to_linear(AudioServer.get_bus_volume_db(0)))
	var current = RESOLUTIONS.find(DisplayServer.window_get_size())
	if current != -1:
		resolution.select(current)

func _on_quit_pressed():
	get_tree().change_scene_to_file("res://menu.tscn")

func _on_volume_value_changed(value):
	AudioServer.set_bus_volume_db(0, linear_to_db(value))

func _on_resolution_item_selected(index):
	DisplayServer.window_set_size(RESOLUTIONS[index])
