extends PanelContainer

signal finis

var boutons := []

func _ready() -> void:
	custom_minimum_size = Vector2(560, 0)
	position = Vector2(1280 / 2 - 280, 80)
	var box := VBoxContainer.new()
	add_child(box)
	var titre := Label.new()
	titre.text = "Améliorations de la boulangerie"
	titre.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	titre.add_theme_font_size_override("font_size", 30)
	box.add_child(titre)
	boutons.append(creer_bouton(box, "Four à pain", func(): acheter(Game.cout_four(), func(): Game.four_level += 1), func(): return "Niveau " + str(Game.four_level)))
	boutons.append(creer_bouton(box, "Machines du fournil", func(): acheter(Game.cout_machine(), func(): Game.machine_level += 1), func(): return "Niveau " + str(Game.machine_level)))
	boutons.append(creer_bouton(box, "Agrandir la boutique", func(): acheter(Game.cout_taille(), func(): Game.taille_level += 1), func(): return "Niveau " + str(Game.taille_level)))
	boutons.append(creer_bouton(box, "Recruter un vendeur", func(): acheter(Game.cout_vendeur(), func(): Game.nb_vendeurs += 1), func(): return str(Game.nb_vendeurs) + " vendeur(s)"))
	boutons.append(creer_bouton(box, "Recruter un boulanger", func(): acheter(Game.cout_boulanger(), func(): Game.nb_boulangers += 1), func(): return str(Game.nb_boulangers) + " boulanger(s)"))
	var fermer := Button.new()
	fermer.text = "Fermer"
	fermer.add_theme_font_size_override("font_size", 26)
	fermer.custom_minimum_size = Vector2(0, 52)
	fermer.pressed.connect(func(): finis.emit())
	box.add_child(fermer)
	Game.argent_change.connect(rafraichir)

func creer_bouton(box: VBoxContainer, nom: String, achat: Callable, niveau: Callable) -> Button:
	var b := Button.new()
	b.add_theme_font_size_override("font_size", 26)
	b.custom_minimum_size = Vector2(0, 56)
	b.pressed.connect(achat)
	box.add_child(b)
	b.set_meta("nom", nom)
	b.set_meta("niveau", niveau)
	return b

func acheter(cout: int, appliquer: Callable) -> void:
	if Game.acheter(cout):
		appliquer.call()
		rafraichir()

func rafraichir() -> void:
	for b in boutons:
		var niveau: Callable = b.get_meta("niveau")
		var cout := 0
		match b.get_meta("nom"):
			"Four à pain": cout = Game.cout_four()
			"Machines du fournil": cout = Game.cout_machine()
			"Agrandir la boutique": cout = Game.cout_taille()
			"Recruter un vendeur": cout = Game.cout_vendeur()
			"Recruter un boulanger": cout = Game.cout_boulanger()
		b.text = b.get_meta("nom") + " - " + niveau.call() + " - " + str(cout) + " pièces"
		b.disabled = Game.argent < cout
