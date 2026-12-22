extends Control

func _on_single_player_pressed() :
	Fade.to("res://main.tscn")

func _on_multi_player_pressed():
	Fade.to("res://Tutorial.tscn")


func _on_options_pressed():
	Fade.to("res://options.tscn")


func _on_quit_pressed():
	get_tree().quit()
	


func _on_credits_pressed():
	Fade.to("res://credits.tscn")
