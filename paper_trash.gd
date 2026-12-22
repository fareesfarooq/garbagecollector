extends TrashItem

func _init():
	trash_type = "paper"
	textures = [
		preload("res://Assets/Standard Trash/trash_box.png"),
		preload("res://Assets/Standard Trash/trash_cup.png"),
	]
	item_names = ["Box", "Paper cup"]
