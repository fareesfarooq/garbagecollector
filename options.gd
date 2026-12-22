extends Control

const RESOLUTIONS = [Vector2i(1920, 1080), Vector2i(1280, 720), Vector2i(800, 600)]

@onready var volume = $MarginContainer/VBoxContainer/Volume
@onready var resolution = $MarginContainer/VBoxContainer/Resolution

const FULLSCREEN = 3

func _ready():
	# Show the current settings instead of the defaults
	volume.set_value_no_signal(db_to_linear(AudioServer.get_bus_volume_db(0)))
	if DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN:
		resolution.select(FULLSCREEN)
		return
	var current = RESOLUTIONS.find(DisplayServer.window_get_size())
	if current != -1:
		resolution.select(current)

func _on_quit_pressed():
	Fade.to("res://menu.tscn")

func _on_volume_value_changed(value):
	AudioServer.set_bus_volume_db(0, linear_to_db(value))

func _on_resolution_item_selected(index):
	if index == FULLSCREEN:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
		return
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	DisplayServer.window_set_size(RESOLUTIONS[index])
