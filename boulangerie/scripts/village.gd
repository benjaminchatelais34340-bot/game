extends Node2D
const PixelFactory = preload("res://scripts/pixel_factory.gd")

const LARG := 1280
const HAUT := 720
const ECH := 1.333

var batiments := []
var boulangerie_rect := Rect2()
var villageois := []
var couche_ui: CanvasLayer
var label_jour: Label
var label_heure: Label
var overlay_nuit: ColorRect
var temps_cycle := 0.0
var construit := false

var couleurs_villageois := [
	Color(0.75, 0.30, 0.25), Color(0.25, 0.45, 0.75), Color(0.30, 0.65, 0.35),
	Color(0.80, 0.65, 0.20), Color(0.60, 0.35, 0.70), Color(0.20, 0.60, 0.65)
]

func _ready() -> void:
	if construit:
		return
	construit = true
	construire_fond()
	construire_batiments()
	construire_ui()

func construire_fond() -> void:
	var img := Image.create(LARG, HAUT, false, Image.FORMAT_RGBA8)
	for y in HAUT:
		for x in LARG:
			var n = PixelFactory.bruit(x, y)
			var c = Color(0.36, 0.56, 0.26)
			if n > 0.82:
				c = Color(0.30, 0.49, 0.22)
			elif n < 0.18:
				c = Color(0.42, 0.62, 0.30)
			img.set_pixel(x, y, c)
	for x in LARG:
		for y in range(344, 403):
			img.set_pixel(x, y, Color(0.72, 0.62, 0.45))
	for y in HAUT:
		for x in range(624, 683):
			img.set_pixel(x, y, Color(0.72, 0.62, 0.45))
	for y in range(200, 344):
		for x in range(266, 310):
			img.set_pixel(x, y, Color(0.72, 0.62, 0.45))
	var sprite := Sprite2D.new()
	sprite.texture = ImageTexture.create_from_image(img)
	sprite.z_index = -10
	add_child(sprite)

func construire_batiments() -> void:
	var defs := [
		{"rect": Rect2(80, 120, 160, 133), "nom": "Café", "toit": Color(0.50, 0.35, 0.20), "mur": Color(0.85, 0.75, 0.55)},
		{"rect": Rect2(400, 107, 173, 147), "nom": "Forge", "toit": Color(0.30, 0.30, 0.35), "mur": Color(0.70, 0.62, 0.55)},
		{"rect": Rect2(80, 453, 173, 147), "nom": "Mairie", "toit": Color(0.25, 0.35, 0.60), "mur": Color(0.88, 0.85, 0.75)},
		{"rect": Rect2(400, 467, 173, 133), "nom": "Épicerie", "toit": Color(0.20, 0.55, 0.35), "mur": Color(0.82, 0.78, 0.62)},
	]
	for d in defs:
		var s := Sprite2D.new()
		s.texture = PixelFactory.maison("maison_" + d["nom"], d["toit"], d["mur"])
		s.scale = Vector2(ECH, ECH)
		s.position = d["rect"].position + Vector2(0, -61)
		s.z_index = 0
		add_child(s)
		batiments.append({"rect": d["rect"], "nom": d["nom"], "porte": Vector2(d["rect"].position.x + d["rect"].size.x / 2, d["rect"].position.y + d["rect"].size.y)})
	var b := Sprite2D.new()
	b.texture = PixelFactory.boulangerie()
	b.scale = Vector2(ECH, ECH)
	boulangerie_rect = Rect2(800, 120, 293, 213)
	b.position = Vector2(boulangerie_rect.position.x, boulangerie_rect.position.y - 27)
	b.z_index = 0
	add_child(b)
	batiments.append({"rect": boulangerie_rect, "nom": "Boulangerie", "porte": Vector2(boulangerie_rect.position.x + boulangerie_rect.size.x / 2, boulangerie_rect.position.y + boulangerie_rect.size.y), "boulangerie": true})

func construire_ui() -> void:
	couche_ui = CanvasLayer.new()
	add_child(couche_ui)
	var barre := ColorRect.new()
	barre.color = Color(0.08, 0.09, 0.12, 0.75)
	barre.size = Vector2(LARG, 58)
	couche_ui.add_child(barre)
	label_jour = Label.new()
	label_jour.position = Vector2(16, 10)
	label_jour.add_theme_font_size_override("font_size", 32)
	couche_ui.add_child(label_jour)
	label_heure = Label.new()
	label_heure.position = Vector2(300, 10)
	label_heure.add_theme_font_size_override("font_size", 32)
	couche_ui.add_child(label_heure)
	var bouton := Button.new()
	bouton.text = "Entrer dans la boulangerie"
	bouton.position = Vector2(LARG - 440, 8)
	bouton.size = Vector2(424, 46)
	bouton.add_theme_font_size_override("font_size", 26)
	bouton.pressed.connect(func(): Game.show_interior.emit())
	couche_ui.add_child(bouton)
	overlay_nuit = ColorRect.new()
	overlay_nuit.color = Color(0.05, 0.08, 0.25, 0.0)
	overlay_nuit.size = Vector2(LARG, HAUT)
	overlay_nuit.mouse_filter = Control.MOUSE_FILTER_IGNORE
	couche_ui.add_child(overlay_nuit)
	Game.jour_change.connect(_rafraichir_jour)
	_rafraichir_jour()

func _rafraichir_jour() -> void:
	if label_jour:
		label_jour.text = "Jour " + str(Game.jour)

func enter() -> void:
	_rafraichir_jour()
	faire_apparaitre_villageois()

func nb_villageois() -> int:
	return 4 + Game.jour * 2

func faire_apparaitre_villageois() -> void:
	for v in villageois:
		if is_instance_valid(v):
			v.queue_free()
	villageois.clear()
	for i in nb_villageois():
		apparaitre_villageois()

func apparaitre_villageois() -> void:
	var v = preload("res://scripts/villager.gd").new()
	var bord := randi() % 4
	var p := Vector2()
	match bord:
		0: p = Vector2(randf() * LARG, -20)
		1: p = Vector2(randf() * LARG, HAUT + 20)
		2: p = Vector2(-20, randf() * HAUT)
		3: p = Vector2(LARG + 20, randf() * HAUT)
	v.position = p
	var ci := randi() % couleurs_villageois.size()
	v.initialiser(couleurs_villageois[ci], Vector2(653, 387))
	add_child(v)
	villageois.append(v)
	v.cible_batiment(batiments[randi() % batiments.size()])

func _process(delta: float) -> void:
	temps_cycle += delta
	var phase = fposmod(temps_cycle / 50.0, 1.0)
	var lum = 0.5 + 0.5 * sin(phase * TAU - PI / 2.0)
	if overlay_nuit:
		overlay_nuit.color.a = clampf(1.0 - lum, 0.0, 1.0) * 0.65
	if label_heure:
		var etat := ""
		if lum > 0.85:
			etat = "Journée ensoleillée"
		elif lum > 0.55:
			etat = "Après-midi"
		elif lum > 0.3:
			etat = "Soirée"
		else:
			etat = "Nuit"
		label_heure.text = etat
	for v in villageois:
		if is_instance_valid(v) and v.est_actif():
			v.deplacer(delta, LARG, HAUT)
			if v.arrive():
				if v.batiment_cible.get("boulangerie", false):
					v.fade_out()
				else:
					v.cible_batiment(batiments[randi() % batiments.size()])
		else:
			v.queue_free()
			villageois.erase(v)
			if villageois.size() < nb_villageois():
				apparaitre_villageois()

func _unhandled_input(event: InputEvent) -> void:
	var p := Vector2()
	var pressed := false
	if event is InputEventScreenTouch and event.pressed:
		p = event.position
		pressed = true
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		p = get_global_mouse_position()
		pressed = true
	if pressed and boulangerie_rect.has_point(p):
		Game.show_interior.emit()
