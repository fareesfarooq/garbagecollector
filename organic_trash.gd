extends TrashItem

func _init():
	trash_type = "organic"
	textures = [
		preload("res://Assets/Standard Trash/trash_apple.png"),
		preload("res://Assets/Standard Trash/trash_bone.png"),
		preload("res://Assets/Standard Trash/trash_chese.png"),
		preload("res://Assets/Standard Trash/trash_bread.png"),
		preload("res://Assets/Standard Trash/trash_leaf.png"),
	]
	item_names = ["Apple", "Bone", "Cheese", "Bread", "Leaf"]
