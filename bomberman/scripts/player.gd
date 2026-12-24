extends Node2D
const PixelFactory = preload("res://scripts/pixel_factory.gd")

var arena: Node2D
var cell := Vector2i(1, 1)
var cible := Vector2i(-1, -1)
var invincible := 0.0
var sprite: Sprite2D

func _ready() -> void:
	sprite = Sprite2D.new()
	sprite.texture = PixelFactory.joueur()
	sprite.scale = Vector2(2.0, 2.0)
	sprite.position = Vector2(0, -6)
	add_child(sprite)
	position = arena.cell_vers_pos(cell)

func update(delta: float, dir: Vector2i) -> void:
	if invincible > 0.0:
		invincible -= delta
		sprite.modulate.a = 0.4 + 0.6 * absf(sin(Time.get_ticks_msec() / 90.0))
	else:
		sprite.modulate.a = 1.0
	var vitesse: float = G.vitesse
	if cible.x >= 0:
		var target_pos: Vector2 = arena.cell_vers_pos(cible)
		var step: float = vitesse * arena.TILE * delta
		var diff := target_pos - position
		if diff.length() <= step:
			position = target_pos
			cell = cible
			cible = Vector2i(-1, -1)
		else:
			position += diff.normalized() * step
	if cible.x < 0 and dir != Vector2i.ZERO:
		var next := cell + dir
		var etat: int = arena.peut_aller(next)
		if etat == 0:
			cible = next
		elif etat == 2:
			var e = arena.ennemi_sur_cell(next)
			if e != null and e.essayer_pousser(dir):
				cible = next
