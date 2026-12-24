extends Node2D
const PixelFactory = preload("res://scripts/pixel_factory.gd")

var vitesse := 55.0
var cible := Vector2.ZERO
var batiment_cible := {}
var actif := true
var disparait := false
var opacite := 1.0
var sprite: Sprite2D

func initialiser(couleur_haut: Color, depart: Vector2) -> void:
	cible = depart
	sprite = Sprite2D.new()
	sprite.texture = PixelFactory.perso("v_" + str(couleur_haut.to_html()), couleur_haut, Color(0.90, 0.72, 0.55))
	sprite.centered = true
	sprite.scale = Vector2(1.333, 1.333)
	sprite.position = Vector2(0, -11)
	add_child(sprite)

func cible_batiment(b: Dictionary) -> void:
	batiment_cible = b
	var porte: Vector2 = b["porte"]
	cible = porte + Vector2(randf() * 40 - 20, 10)

func deplacer(delta: float, larg: float, haut: float) -> void:
	if disparait:
		opacite -= delta * 1.5
		sprite.modulate.a = maxf(opacite, 0.0)
		if opacite <= 0.0:
			actif = false
		return
	var dir := cible - position
	if dir.length() > 4.0:
		position += dir.normalized() * vitesse * delta
		if sprite:
			sprite.flip_h = dir.x < 0
			sprite.position.y = -11 + sin(Time.get_ticks_msec() / 120.0) * 1.5

func arrive() -> bool:
	return (cible - position).length() <= 6.0

func est_actif() -> bool:
	return actif

func fade_out() -> void:
	disparait = true
