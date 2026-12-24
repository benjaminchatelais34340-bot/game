extends Node2D
const PixelFactory = preload("res://scripts/pixel_factory.gd")

var vitesse := 75.0
var cible := Vector2.ZERO
var etape := "preparer"
var temporisateur := 0.0
var poste := 0
var sprite: Sprite2D

func initialiser(couleur_haut: Color, est_boulanger: bool) -> void:
	var peau := Color(0.90, 0.72, 0.55)
	if est_boulanger:
		peau = Color(0.85, 0.65, 0.50)
	sprite = Sprite2D.new()
	var nom = ("b_" if est_boulanger else "v_") + couleur_haut.to_html()
	sprite.texture = PixelFactory.perso(nom, couleur_haut, peau)
	sprite.centered = true
	sprite.scale = Vector2(1.333, 1.333)
	sprite.position = Vector2(0, -11)
	add_child(sprite)

func deplacer(delta: float) -> void:
	var dir := cible - position
	if dir.length() > 4.0:
		position += dir.normalized() * vitesse * delta
		if sprite:
			sprite.flip_h = dir.x < 0
			sprite.position.y = -11 + absf(sin(Time.get_ticks_msec() / 150.0)) * 1.5

func arrive() -> bool:
	return (cible - position).length() <= 5.0
