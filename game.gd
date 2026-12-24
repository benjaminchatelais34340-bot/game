extends Node

var niveau = 1
var vies = 5
var score = 0
var meilleur_score = 0
var cle_trouvee = false
var compagnon_utilise = false

func _ready():
	charger_score()

func charger_score():
	var config = ConfigFile.new()
	if config.load("user://save.cfg") == OK:
		meilleur_score = config.get_value("score", "meilleur", 0)

func ajouter_score(points):
	score += points
	if score > meilleur_score:
		meilleur_score = score

func sauvegarder_score():
	var config = ConfigFile.new()
	config.set_value("score", "meilleur", meilleur_score)
	config.save("user://save.cfg")

func largeur_map():
	return 1080 + (niveau - 1) * 270

func hauteur_map():
	return 1920 + (niveau - 1) * 640

func position_depart():
	return Vector2(largeur_map() / 2.0, hauteur_map() - 100)

func position_sortie():
	return Vector2(largeur_map() / 2.0, 100)
