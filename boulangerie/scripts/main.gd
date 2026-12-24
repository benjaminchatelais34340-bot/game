extends Node2D

var village: Node2D
var interieur: Node2D

func _ready() -> void:
	village = preload("res://scripts/village.gd").new()
	interieur = preload("res://scripts/bakery_interior.gd").new()
	add_child(village)
	add_child(interieur)
	interieur.visible = false
	Game.show_interior.connect(_on_show_interior)
	Game.show_village.connect(_on_show_village)
	village.enter()

func _on_show_interior() -> void:
	village.visible = false
	interieur.visible = true
	interieur.enter()

func _on_show_village() -> void:
	interieur.visible = false
	village.visible = true
	village.enter()
