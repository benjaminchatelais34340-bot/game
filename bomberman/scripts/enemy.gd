extends Node2D
const PixelFactory = preload("res://scripts/pixel_factory.gd")

var arena: Node2D
var cell := Vector2i(0, 0)
var cible := Vector2i(-1, -1)
var type := 0
var fuse := 6.0
var intervalle := 0.7
var compteur := 0.0
var sprite: Sprite2D

func _ready() -> void:
	sprite = Sprite2D.new()
	sprite.texture = PixelFactory.bombe_ennemi(false)
	sprite.scale = Vector2(2.0, 2.0)
	sprite.position = Vector2(0, -6)
	add_child(sprite)

func update(delta: float) -> void:
	fuse -= delta
	var danger := fuse < 2.0
	sprite.texture = PixelFactory.bombe_ennemi(danger and int(Time.get_ticks_msec() / 150.0) % 2 == 0)
	if fuse <= 0.0:
		var c := cell
		arena.tuer_ennemi_silencieux(self)
		arena.exploser(c, 2)
		return
	if cible.x >= 0:
		var target_pos: Vector2 = arena.cell_vers_pos(cible)
		var step: float = 2.2 * arena.TILE * delta
		var diff := target_pos - position
		if diff.length() <= step:
			position = target_pos
			cell = cible
			cible = Vector2i(-1, -1)
		else:
			position += diff.normalized() * step
	if cible.x < 0:
		compteur -= delta
		if compteur <= 0.0:
			compteur = intervalle
			var dir := choisir_direction()
			if dir != Vector2i.ZERO and arena.peut_aller(cell + dir) == 0:
				cible = cell + dir

func choisir_direction() -> Vector2i:
	var dirs := [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]
	if type == 1 and arena.joueur != null:
		var j: Vector2i = arena.joueur.cell
		var dx := j.x - cell.x
		var dy := j.y - cell.y
		if abs(dx) > abs(dy):
			return Vector2i(signi(dx), 0)
		elif dy != 0:
			return Vector2i(0, signi(dy))
	return dirs[randi() % dirs.size()]

func signi(v: int) -> int:
	return 1 if v > 0 else (-1 if v < 0 else 0)

func essayer_pousser(dir: Vector2i) -> bool:
	if cible.x >= 0:
		return false
	var next := cell + dir
	if arena.peut_aller(next) == 0:
		cible = next
		return true
	return false
