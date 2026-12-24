extends Area2D

var transition_en_cours = false

func _ready():
	add_to_group("sortie")

func _process(_delta):
	if transition_en_cours or not Game.cle_trouvee:
		return
	var joueur = get_tree().get_first_node_in_group("joueur")
	if not is_instance_valid(joueur):
		return
	if global_position.distance_to(joueur.global_position) <= 62.0:
		declencher_transition()

func _on_body_entered(corps):
	if corps.is_in_group("joueur"):
		declencher_transition()

func declencher_transition():
	if transition_en_cours or not Game.cle_trouvee:
		return
	transition_en_cours = true
	var main = get_tree().get_first_node_in_group("main")
	if main != null and main.has_method("jouer_transition_niveau"):
		main.jouer_transition_niveau(Game.niveau + 1)
	else:
		Game.niveau += 1
		Game.cle_trouvee = false
		get_tree().call_deferred("reload_current_scene")
