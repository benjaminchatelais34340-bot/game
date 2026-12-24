extends Node2D
const PixelFactory = preload("res://scripts/pixel_factory.gd")

const LARG := 1280
const HAUT := 720
const ECH := 1.333

var construit := false
var clients := []
var vendeurs := []
var boulangers := []
var clients_spawned := 0
var compteur_spawn := 0.0
var couche_ui: CanvasLayer
var label_argent: Label
var label_pain: Label
var label_jour: Label
var barre_jour: ColorRect
var overlay_nuit: ColorRect
var panneau_magasin: PanelContainer
var panneau_fin: PanelContainer
var label_fin: Label
var sprite_four: Sprite2D
var sprite_petrin: Sprite2D
var sprite_etagere: Sprite2D
var popup_pain: Label
var compteur_popup := 0.0
var couleurs_clients := [
	Color(0.75, 0.30, 0.25), Color(0.25, 0.45, 0.75), Color(0.30, 0.65, 0.35),
	Color(0.80, 0.65, 0.20), Color(0.60, 0.35, 0.70), Color(0.20, 0.60, 0.65)
]

var POS_PETRIN := Vector2(200, 200)
var POS_FOUR := Vector2(560, 200)
var POS_ETAGERE := Vector2(907, 200)
var POS_PORTE := Vector2(640, 683)

func _ready() -> void:
	if construit:
		return
	construit = true
	construire_salle()
	construire_ui()
	Game.argent_change.connect(_rafraichir_hud)
	Game.pain_change.connect(_rafraichir_hud)
	Game.jour_change.connect(_rafraichir_hud)

func construire_salle() -> void:
	var fond := TextureRect.new()
	fond.texture = PixelFactory.plancher()
	fond.stretch_mode = TextureRect.STRETCH_TILE
	fond.size = Vector2(LARG, HAUT)
	fond.z_index = -10
	add_child(fond)
	var mur := TextureRect.new()
	mur.texture = PixelFactory.mur()
	mur.stretch_mode = TextureRect.STRETCH_TILE
	mur.size = Vector2(LARG, 56)
	mur.z_index = -5
	add_child(mur)
	var comptoir := TextureRect.new()
	comptoir.texture = PixelFactory.comptoir()
	comptoir.stretch_mode = TextureRect.STRETCH_TILE
	comptoir.position = Vector2(80, 328)
	comptoir.size = Vector2(1120, 48)
	add_child(comptoir)
	var porte := Sprite2D.new()
	porte.texture = PixelFactory.porte()
	porte.scale = Vector2(ECH, ECH)
	porte.position = POS_PORTE - Vector2(11, 29)
	add_child(porte)
	sprite_petrin = Sprite2D.new()
	sprite_petrin.texture = PixelFactory.petrin()
	sprite_petrin.scale = Vector2(ECH, ECH)
	sprite_petrin.position = POS_PETRIN
	add_child(sprite_petrin)
	sprite_four = Sprite2D.new()
	sprite_four.texture = PixelFactory.four(false)
	sprite_four.scale = Vector2(ECH, ECH)
	sprite_four.position = POS_FOUR
	add_child(sprite_four)
	sprite_etagere = Sprite2D.new()
	sprite_etagere.texture = PixelFactory.etagere()
	sprite_etagere.scale = Vector2(ECH, ECH)
	sprite_etagere.position = POS_ETAGERE
	add_child(sprite_etagere)
	var etiquette := Label.new()
	etiquette.text = "Fournil"
	etiquette.position = Vector2(27, 61)
	etiquette.add_theme_font_size_override("font_size", 28)
	etiquette.modulate = Color(0.6, 0.45, 0.3)
	add_child(etiquette)
	var etiquette2 := Label.new()
	etiquette2.text = "Boutique"
	etiquette2.position = Vector2(27, 400)
	etiquette2.add_theme_font_size_override("font_size", 28)
	etiquette2.modulate = Color(0.6, 0.45, 0.3)
	add_child(etiquette2)

func construire_ui() -> void:
	couche_ui = CanvasLayer.new()
	add_child(couche_ui)
	var barre := ColorRect.new()
	barre.color = Color(0.08, 0.09, 0.12, 0.75)
	barre.size = Vector2(LARG, 58)
	couche_ui.add_child(barre)
	label_argent = Label.new()
	label_argent.position = Vector2(16, 10)
	label_argent.add_theme_font_size_override("font_size", 32)
	couche_ui.add_child(label_argent)
	label_pain = Label.new()
	label_pain.position = Vector2(320, 10)
	label_pain.add_theme_font_size_override("font_size", 32)
	couche_ui.add_child(label_pain)
	label_jour = Label.new()
	label_jour.position = Vector2(575, 10)
	label_jour.add_theme_font_size_override("font_size", 32)
	couche_ui.add_child(label_jour)
	var fond_barre := ColorRect.new()
	fond_barre.color = Color(0.25, 0.25, 0.3)
	fond_barre.position = Vector2(750, 18)
	fond_barre.size = Vector2(240, 22)
	couche_ui.add_child(fond_barre)
	barre_jour = ColorRect.new()
	barre_jour.color = Color(0.95, 0.75, 0.25)
	barre_jour.position = Vector2(750, 18)
	barre_jour.size = Vector2(240, 22)
	couche_ui.add_child(barre_jour)
	var b_magasin := Button.new()
	b_magasin.text = "Améliorations"
	b_magasin.position = Vector2(LARG - 640, 8)
	b_magasin.size = Vector2(200, 46)
	b_magasin.add_theme_font_size_override("font_size", 24)
	b_magasin.pressed.connect(_on_magasin)
	couche_ui.add_child(b_magasin)
	var b_fin := Button.new()
	b_fin.text = "Fin de journée"
	b_fin.position = Vector2(LARG - 430, 8)
	b_fin.size = Vector2(200, 46)
	b_fin.add_theme_font_size_override("font_size", 24)
	b_fin.pressed.connect(fin_de_journee)
	couche_ui.add_child(b_fin)
	var b_village := Button.new()
	b_village.text = "Voir le village"
	b_village.position = Vector2(LARG - 220, 8)
	b_village.size = Vector2(208, 46)
	b_village.add_theme_font_size_override("font_size", 24)
	b_village.pressed.connect(func(): Game.show_village.emit())
	couche_ui.add_child(b_village)
	overlay_nuit = ColorRect.new()
	overlay_nuit.color = Color(0.05, 0.08, 0.25, 0.0)
	overlay_nuit.size = Vector2(LARG, HAUT)
	overlay_nuit.mouse_filter = Control.MOUSE_FILTER_IGNORE
	couche_ui.add_child(overlay_nuit)
	popup_pain = Label.new()
	popup_pain.add_theme_font_size_override("font_size", 34)
	popup_pain.position = POS_ETAGERE + Vector2(-27, -53)
	popup_pain.modulate = Color(1, 1, 1, 0)
	add_child(popup_pain)
	construire_panneau_magasin()
	construire_panneau_fin()
	_rafraichir_hud()

func construire_panneau_magasin() -> void:
	panneau_magasin = preload("res://scripts/upgrade_panel.gd").new()
	panneau_magasin.visible = false
	couche_ui.add_child(panneau_magasin)
	panneau_magasin.finis.connect(_on_magasin_ferme)

func construire_panneau_fin() -> void:
	panneau_fin = PanelContainer.new()
	panneau_fin.visible = false
	couche_ui.add_child(panneau_fin)
	var box := VBoxContainer.new()
	box.custom_minimum_size = Vector2(560, 0)
	panneau_fin.add_child(box)
	label_fin = Label.new()
	label_fin.add_theme_font_size_override("font_size", 28)
	label_fin.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(label_fin)
	var b := Button.new()
	b.text = "Jour suivant"
	b.add_theme_font_size_override("font_size", 28)
	b.custom_minimum_size = Vector2(0, 56)
	b.pressed.connect(_jour_suivant)
	box.add_child(b)
	panneau_fin.position = Vector2(LARG / 2 - 290, HAUT / 2 - 120)

func _on_magasin() -> void:
	panneau_magasin.visible = not panneau_magasin.visible
	if panneau_magasin.visible:
		panneau_magasin.rafraichir()

func _on_magasin_ferme() -> void:
	panneau_magasin.visible = false

func _jour_suivant() -> void:
	panneau_fin.visible = false
	Game.nouveau_jour()
	clients_spawned = 0
	compteur_spawn = 0.0
	for c in clients:
		if is_instance_valid(c):
			c.queue_free()
	clients.clear()
	Game.show_village.emit()

func enter() -> void:
	clients_spawned = 0
	compteur_spawn = 0.0
	Game.jour_actif = true
	for c in clients:
		if is_instance_valid(c):
			c.queue_free()
	clients.clear()
	assurer_employes()
	_rafraichir_hud()

func assurer_employes() -> void:
	while vendeurs.size() < Game.nb_vendeurs:
		var v = preload("res://scripts/employee.gd").new()
		v.initialiser(Color(0.85, 0.30, 0.20), false)
		v.poste = vendeurs.size()
		v.cible = position_vendeur(v.poste)
		v.position = v.cible
		add_child(v)
		vendeurs.append(v)
	while boulangers.size() < Game.nb_boulangers:
		var b = preload("res://scripts/employee.gd").new()
		b.initialiser(Color(0.95, 0.92, 0.85), true)
		b.etape = "preparer"
		b.temporisateur = Game.vitesse_preparation()
		b.cible = POS_PETRIN
		b.position = POS_PETRIN
		add_child(b)
		boulangers.append(b)

func position_file(i: int) -> Vector2:
	return Vector2(253 + i * 173, 464)

func position_vendeur(i: int) -> Vector2:
	return Vector2(253 + i * 173, 296)

func _rafraichir_hud() -> void:
	if label_argent:
		label_argent.text = str(int(Game.argent)) + " pièces"
	if label_pain:
		label_pain.text = "Pain : " + str(Game.pain)
	if label_jour:
		label_jour.text = "Jour " + str(Game.jour)

func _process(delta: float) -> void:
	if not Game.jour_actif:
		return
	Game.temps_jour += delta
	if barre_jour:
		barre_jour.size.x = 240.0 * (1.0 - Game.percent_jour())
	var phase = fposmod(Game.temps_jour / Game.DUREE_JOUR, 1.0)
	var lum = 0.5 + 0.5 * sin(phase * TAU - PI / 2.0)
	overlay_nuit.color.a = clampf(1.0 - lum, 0.0, 1.0) * 0.45
	gerer_clients(delta)
	gerer_vendeurs(delta)
	gerer_boulangers(delta)
	if popup_pain and popup_pain.modulate.a > 0.0:
		compteur_popup -= delta
		popup_pain.position.y -= 40.0 * delta
		if compteur_popup <= 0.0:
			popup_pain.modulate.a = 0.0
	if Game.temps_jour >= Game.DUREE_JOUR:
		fin_de_journee()

func gerer_clients(delta: float) -> void:
	compteur_spawn += delta
	var intervalle = Game.DUREE_JOUR / max(1, Game.clients_du_jour())
	if compteur_spawn >= intervalle and clients_spawned < Game.clients_du_jour() and clients.size() < Game.capacite_clients():
		compteur_spawn = 0.0
		clients_spawned += 1
		spawn_client()
	for i in range(clients.size() - 1, -1, -1):
		var c = clients[i]
		if not is_instance_valid(c):
			clients.remove_at(i)
			continue
		c.deplacer(delta)
		if c.etape == "file" and c.arrive():
			c.etape = "attend"
		elif c.etape == "part" and c.arrive():
			c.queue_free()
			clients.remove_at(i)
		elif c.etape == "attend":
			c.patience -= delta
			if c.patience <= 0.0 and not c.servi:
				c.content = false
				c.partir()
				Game.clients_perdus += 1
				clients.remove_at(i)

func spawn_client() -> void:
	var c = preload("res://scripts/customer.gd").new()
	var ci := randi() % couleurs_clients.size()
	c.initialiser(couleurs_clients[ci])
	c.position = POS_PORTE
	c.slot = clients.size()
	c.cible = position_file(c.slot)
	c.etape = "file"
	add_child(c)
	clients.append(c)

func gerer_vendeurs(delta: float) -> void:
	for i in range(vendeurs.size()):
		var v = vendeurs[i]
		if i >= Game.capacite_clients():
			continue
		var c = client_du_slot(i)
		if c != null and c.etape == "attend" and not c.servi:
			v.temporisateur -= delta
			if v.temporisateur <= 0.0:
				v.temporisateur = 1.4
				if Game.prendre_pain():
					c.servi = true
					c.bulle.visible = true
					Game.ajouter_argent(Game.prix_pain())
					Game.clients_serves += 1
					c.partir()
				else:
					c.patience -= 3.0
		else:
			v.temporisateur = 0.0
		v.cible = position_vendeur(i)
		v.deplacer(delta)

func client_du_slot(i: int):
	for c in clients:
		if is_instance_valid(c) and c.slot == i and c.etape == "attend":
			return c
	return null

func gerer_boulangers(delta: float) -> void:
	var cuisson := false
	for b in boulangers:
		match b.etape:
			"preparer":
				b.temporisateur -= delta
				if b.temporisateur <= 0.0:
					b.etape = "vers_four"
					b.cible = POS_FOUR
			"vers_four":
				b.deplacer(delta)
				if b.arrive():
					b.etape = "cuire"
					b.temporisateur = Game.vitesse_cuisson()
			"cuire":
				cuisson = true
				b.temporisateur -= delta
				if b.temporisateur <= 0.0:
					Game.ajouter_pain(1)
					montrer_popup_pain()
					b.etape = "vers_etagere"
					b.cible = POS_ETAGERE
			"vers_etagere":
				b.deplacer(delta)
				if b.arrive():
					b.etape = "vers_petrin"
					b.cible = POS_PETRIN
			"vers_petrin":
				b.deplacer(delta)
				if b.arrive():
					b.etape = "preparer"
					b.temporisateur = Game.vitesse_preparation()
	if sprite_four:
		sprite_four.texture = PixelFactory.four(cuisson)

func montrer_popup_pain() -> void:
	popup_pain.text = "+1 pain !"
	popup_pain.modulate.a = 1.0
	popup_pain.position = POS_ETAGERE + Vector2(-27, -53)
	compteur_popup = 1.2

func fin_de_journee() -> void:
	if not Game.jour_actif:
		return
	Game.jour_actif = false
	label_fin.text = "Fin du jour " + str(Game.jour) + "\nClients servis : " + str(Game.clients_serves) + "\nClients perdus : " + str(Game.clients_perdus) + "\nArgent gagné : " + str(int(Game.argent_gagne_jour)) + " pièces\nPain restant : " + str(Game.pain)
	panneau_fin.visible = true
