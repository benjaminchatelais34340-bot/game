extends Node2D

func _ready():
	get_tree().paused = false
	for enfant in get_children():
		if enfant is Button:
			enfant.pressed.connect(_on_jouer_pressed)
			print("Bouton connecté")

func _on_jouer_pressed():
	get_tree().change_scene_to_file("res://parc1.tscn")
