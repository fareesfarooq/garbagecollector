extends TrashItem

func _init():
	trash_type = "plastic"
	textures = [
		preload("res://Assets/Standard Trash/trash_plastic.png"),
		preload("res://Assets/Standard Trash/trash_bottle.png"),
	]
	item_names = ["Plastic bag", "Bottle"]
