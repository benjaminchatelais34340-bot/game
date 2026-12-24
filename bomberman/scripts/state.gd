extends Node

signal hud_changed

var score := 0
var vies := 3
var niveau := 1
var bombes_max := 1
var portee := 2
var vitesse := 4.5

func reset() -> void:
	score = 0
	vies = 3
	niveau = 1
	bombes_max = 1
	portee = 2
	vitesse = 4.5
	hud_changed.emit()

func ajouter_score(p: int) -> void:
	score += p
	hud_changed.emit()

func perdre_vie() -> void:
	vies -= 1
	hud_changed.emit()
