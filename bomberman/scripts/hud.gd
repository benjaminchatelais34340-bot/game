extends CanvasLayer

var label_score: Label
var label_niveau: Label
var label_bonus: Label
var coeurs := []

func _ready() -> void:
	var barre := ColorRect.new()
	barre.color = Color(0.08, 0.09, 0.12, 0.8)
	barre.size = Vector2(1280, 64)
	add_child(barre)
	label_score = Label.new()
	label_score.position = Vector2(16, 12)
	label_score.add_theme_font_size_override("font_size", 32)
	add_child(label_score)
	label_niveau = Label.new()
	label_niveau.position = Vector2(560, 12)
	label_niveau.add_theme_font_size_override("font_size", 32)
	add_child(label_niveau)
	label_bonus = Label.new()
	label_bonus.position = Vector2(880, 12)
	label_bonus.add_theme_font_size_override("font_size", 30)
	add_child(label_bonus)
	for i in 3:
		var s := Sprite2D.new()
		s.texture = preload("res://scripts/pixel_factory.gd").coeur()
		s.position = Vector2(400 + i * 40, 32)
		s.scale = Vector2(1.2, 1.2)
		add_child(s)
		coeurs.append(s)
	G.hud_changed.connect(rafraichir)
	rafraichir()

func rafraichir() -> void:
	label_score.text = "Score : " + str(G.score)
	label_niveau.text = "Niveau " + str(G.niveau)
	label_bonus.text = "Bombes x" + str(G.bombes_max) + "  Portée x" + str(G.portee) + "  Vitesse x" + str(int(G.vitesse * 10))
	for i in coeurs.size():
		coeurs[i].visible = i < G.vies
