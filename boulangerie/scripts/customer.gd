extends Node2D
const PixelFactory = preload("res://scripts/pixel_factory.gd")

var vitesse := 95.0
var cible := Vector2.ZERO
var etape := "arrive"
var patience := 9.0
var servi := false
var parti := false
var content := true
var slot := 0
var sprite: Sprite2D
var bulle: Sprite2D

func partir() -> void:
	etape = "part"
	cible = Vector2(480, 512)
	bulle.visible = servi

func initialiser(couleur_haut: Color) -> void:
	sprite = Sprite2D.new()
	sprite.texture = PixelFactory.perso("c_" + couleur_haut.to_html(), couleur_haut, Color(0.88, 0.68, 0.52))
	sprite.centered = true
	sprite.position = Vector2(0, -8)
	add_child(sprite)
	bulle = Sprite2D.new()
	bulle.texture = PixelFactory.pain()
	bulle.position = Vector2(10, -22)
	bulle.visible = false
	add_child(bulle)

func deplacer(delta: float) -> void:
	var dir := cible - position
	if dir.length() > 4.0:
		position += dir.normalized() * vitesse * delta
		if sprite:
			sprite.flip_h = dir.x < 0
			sprite.position.y = -8 + absf(sin(Time.get_ticks_msec() / 130.0)) * 2.0

func arrive() -> bool:
	return (cible - position).length() <= 5.0
