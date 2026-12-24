extends Sprite2D

var temps = 0.0
var prochain_comportement = 2.0
var duree_comportement = 0.0
var comportement = "idle"
var position_depart = Vector2.ZERO
var echelle_depart = Vector2.ONE
var bulle: Label

func _ready():
	process_mode = Node.PROCESS_MODE_ALWAYS
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	hframes = 8
	vframes = 1
	frame = 0
	position_depart = position
	echelle_depart = scale
	prochain_comportement = randf_range(1.5, 3.0)
	bulle = Label.new()
	bulle.text = "WOOF!"
	bulle.add_theme_font_size_override("font_size", 24)
	bulle.add_theme_color_override("font_color", Color(1.0, 0.90, 0.55))
	bulle.add_theme_color_override("font_outline_color", Color(0.05, 0.10, 0.12))
	bulle.add_theme_constant_override("outline_size", 4)
	bulle.scale = Vector2(1.0 / echelle_depart.x, 1.0 / echelle_depart.y)
	bulle.position = Vector2(18, -28)
	bulle.visible = false
	add_child(bulle)

func _process(delta):
	temps += delta
	position.y = position_depart.y + sin(temps * 2.0) * 2.0
	if comportement == "idle":
		frame = int(temps * 2.0) % 2
		rotation = sin(temps * 1.4) * 0.015
		scale = echelle_depart * (1.0 + sin(temps * 2.0) * 0.012)
	if duree_comportement > 0.0:
		duree_comportement -= delta
		if comportement == "gratte":
			frame = 4 + int(temps * 10.0) % 2
			rotation = -0.12 + sin(temps * 18.0) * 0.08
		elif comportement == "aboie":
			frame = 6 + int(temps * 12.0) % 2
			scale = echelle_depart * (1.0 + sin(temps * 20.0) * 0.04)
			bulle.visible = true
			bulle.modulate.a = clampf(duree_comportement / 0.8, 0.0, 1.0)
		if duree_comportement <= 0.0:
			terminer_comportement()
	else:
		prochain_comportement -= delta
		if prochain_comportement <= 0.0:
			choisir_comportement()

func choisir_comportement():
	var choix = randi() % 4
	duree_comportement = 1.1
	match choix:
		0:
			comportement = "regard_gauche"
			frame = 2
			rotation = -0.03
		1:
			comportement = "regard_droite"
			frame = 3
			rotation = 0.03
		2:
			comportement = "gratte"
			frame = 4
			position.x = position_depart.x - 5.0
		3:
			comportement = "aboie"
			frame = 6
			bulle.visible = true
	prochain_comportement = randf_range(2.5, 5.0)

func terminer_comportement():
	comportement = "idle"
	frame = 0
	rotation = 0.0
	flip_h = false
	scale = echelle_depart
	position = position_depart
	bulle.visible = false
	prochain_comportement = randf_range(2.0, 4.0)
