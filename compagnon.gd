extends Node2D

const VITESSE = 280.0
const RAYON_VISION = 650.0
const DUREE_VIE = 5.0
const TEXTURE_MARCHE = preload("res://assets/dogs8/hero_32_directions.png")

var cible: Node2D
var sprite: Sprite2D
var temps = 0.0
var duree_vie = DUREE_VIE
var attaque_effectuee = false

func texture_direction(ligne: int, image: int) -> Texture2D:
	return TEXTURE_MARCHE

func direction_vers_colonne(direction: Vector2) -> int:
	if direction == Vector2.ZERO:
		return 0
	var angle = direction.angle()
	return wrapi(int(round((PI / 2.0 - angle) / (TAU / 32.0))), 0, 32)

func _ready():
	add_to_group("compagnon")
	z_index = 5
	creer_ombre()
	sprite = Sprite2D.new()
	sprite.texture = TEXTURE_MARCHE
	sprite.hframes = 32
	sprite.vframes = 5
	sprite.frame_coords = Vector2i(8, 1)
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.scale = Vector2(2.0, 2.0)
	add_child(sprite)
	cible = chercher_cible()

func creer_ombre():
	var ombre = Polygon2D.new()
	var points = PackedVector2Array()
	for i in range(16):
		points.append(Vector2(cos(i * TAU / 16.0) * 22.0, sin(i * TAU / 16.0) * 9.0))
	ombre.polygon = points
	ombre.color = Color(0.02, 0.05, 0.06, 0.28)
	ombre.position = Vector2(3, 20)
	ombre.z_index = -1
	add_child(ombre)

func chercher_cible() -> Node2D:
	var meilleure = null
	var distance_min = RAYON_VISION
	for monstre in get_tree().get_nodes_in_group("monstres"):
		if not is_instance_valid(monstre) or monstre.mort:
			continue
		var distance = global_position.distance_to(monstre.global_position)
		if distance < distance_min:
			distance_min = distance
			meilleure = monstre
	return meilleure

func _physics_process(delta):
	if attaque_effectuee:
		return
	temps += delta
	duree_vie -= delta
	if cible == null or not is_instance_valid(cible) or cible.mort:
		cible = chercher_cible()
	if cible == null:
		if duree_vie <= 0.0:
			queue_free()
		return
	var direction = (cible.global_position - global_position).normalized()
	var colonne = direction_vers_colonne(direction)
	sprite.frame_coords = Vector2i(colonne, 1 + int(temps * 12.0) % 4)
	sprite.position.y = -abs(sin(temps * 14.0)) * 2.0
	global_position = global_position.move_toward(cible.global_position, VITESSE * delta)
	if global_position.distance_to(cible.global_position) < 48.0:
		attaque_effectuee = true
		if cible.has_method("subir_degats"):
			cible.subir_degats(999, 50)
		var main = get_tree().get_first_node_in_group("main")
		if main != null and main.has_method("effet_impact"):
			main.effet_impact(cible.global_position, Color(1.0, 0.85, 0.45))
		queue_free()
		return
	if duree_vie <= 0.0:
		queue_free()
