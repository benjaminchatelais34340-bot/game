extends Node2D
const Arena = preload("res://scripts/arena.gd")

var arena: Node2D
var hud: CanvasLayer
var controles: CanvasLayer
var etat := "jeu"
var dir_clavier := Vector2i.ZERO
var panneau: PanelContainer
var label_panneau: Label
var bouton_panneau: Button

func _ready() -> void:
	arena = Arena.new()
	add_child(arena)
	arena.joueur_touche.connect(_on_joueur_touche)
	arena.niveau_termine.connect(_on_niveau_termine)
	hud = preload("res://scripts/hud.gd").new()
	add_child(hud)
	controles = preload("res://scripts/controls.gd").new()
	add_child(controles)
	controles.bombe_pressed.connect(_on_bombe)
	construire_panneau()

func construire_panneau() -> void:
	panneau = PanelContainer.new()
	panneau.visible = false
	add_child(panneau)
	var box := VBoxContainer.new()
	box.custom_minimum_size = Vector2(560, 0)
	panneau.add_child(box)
	label_panneau = Label.new()
	label_panneau.add_theme_font_size_override("font_size", 30)
	label_panneau.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(label_panneau)
	bouton_panneau = Button.new()
	bouton_panneau.add_theme_font_size_override("font_size", 28)
	bouton_panneau.custom_minimum_size = Vector2(0, 56)
	bouton_panneau.pressed.connect(_on_bouton_panneau)
	box.add_child(bouton_panneau)
	panneau.position = Vector2(1280 / 2 - 290, 720 / 2 - 110)

func _on_bombe() -> void:
	if etat == "jeu":
		arena.poser_bombe(arena.joueur.cell)

func _on_joueur_touche() -> void:
	G.perdre_vie()
	if G.vies <= 0:
		etat = "gameover"
		label_panneau.text = "Partie terminée !\nScore final : " + str(G.score) + "\nNiveau atteint : " + str(G.niveau)
		bouton_panneau.text = "Recommencer"
		panneau.visible = true
	else:
		arena.reinitialiser_joueur()

func _on_niveau_termine() -> void:
	if etat != "jeu":
		return
	etat = "niveau_suivant"
	label_panneau.text = "Niveau " + str(G.niveau) + " terminé !\nScore : " + str(G.score)
	bouton_panneau.text = "Niveau suivant"
	panneau.visible = true

func _on_bouton_panneau() -> void:
	panneau.visible = false
	if etat == "gameover":
		G.reset()
		etat = "jeu"
		arena.generer(1)
	elif etat == "niveau_suivant":
		G.niveau += 1
		G.hud_changed.emit()
		etat = "jeu"
		arena.generer(G.niveau)

func _process(delta: float) -> void:
	if etat != "jeu":
		return
	var dir := dir_clavier
	if dir == Vector2i.ZERO:
		dir = controles.dir
	arena.update(delta, dir)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_LEFT, KEY_A: dir_clavier = Vector2i(-1, 0)
			KEY_RIGHT, KEY_D: dir_clavier = Vector2i(1, 0)
			KEY_UP, KEY_W: dir_clavier = Vector2i(0, -1)
			KEY_DOWN, KEY_S: dir_clavier = Vector2i(0, 1)
			KEY_SPACE: _on_bombe()
	elif event is InputEventKey and not event.pressed:
		match event.keycode:
			KEY_LEFT, KEY_A:
				if dir_clavier == Vector2i(-1, 0): dir_clavier = Vector2i.ZERO
			KEY_RIGHT, KEY_D:
				if dir_clavier == Vector2i(1, 0): dir_clavier = Vector2i.ZERO
			KEY_UP, KEY_W:
				if dir_clavier == Vector2i(0, -1): dir_clavier = Vector2i.ZERO
			KEY_DOWN, KEY_S:
				if dir_clavier == Vector2i(0, 1): dir_clavier = Vector2i.ZERO
