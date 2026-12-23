extends CharacterBody2D

const VITESSE = 110.0
const VITESSE_PATROUILLE = 55.0
const RAYON_VISION = 420.0
const MAX_VIE = 3

var stun = 0.0
var vie = MAX_VIE
var barre_vie: ProgressBar
var visuel: Node2D
var direction_patrouille = Vector2.RIGHT
var temps_direction = 0.0
var temps_animation = 0.0
var attaque_cooldown = 0.0
var mort = false

func _ready():
	add_to_group("monstres")
	collision_layer = 2
	collision_mask = 1
	for enfant in get_children():
		if enfant is Sprite2D:
			enfant.visible = false
	creer_visuel()
	creer_barre_vie()
	direction_patrouille = Vector2.RIGHT.rotated(randf() * TAU)
	temps_direction = randf_range(1.5, 3.5)

func creer_visuel():
	var existant = get_node_or_null("Visuel")
	if existant != null:
		visuel = existant as Node2D
		return
	visuel = Node2D.new()
	visuel.name = "Visuel"
	add_child(visuel)
	var forme = PackedVector2Array([
		Vector2(-24, -12),
		Vector2(18, -12),
		Vector2(28, 0),
		Vector2(18, 12),
		Vector2(-24, 12),
		Vector2(-32, 0)
	])
	var ombre = Polygon2D.new()
	ombre.polygon = forme
	ombre.color = Color(0, 0, 0, 0.25)
	ombre.position = Vector2(4, 6)
	ombre.z_index = -1
	visuel.add_child(ombre)
	var corps = Polygon2D.new()
	corps.polygon = forme
	corps.color = Color(0.36, 0.12, 0.08)
	visuel.add_child(corps)
	var dos = Polygon2D.new()
	dos.polygon = PackedVector2Array([
		Vector2(-20, -8),
		Vector2(14, -8),
		Vector2(20, 0),
		Vector2(14, 8),
		Vector2(-20, 8),
		Vector2(-26, 0)
	])
	dos.color = Color(0.55, 0.20, 0.10)
	dos.position = Vector2(0, -3)
	visuel.add_child(dos)
	var tete = Polygon2D.new()
	tete.polygon = PackedVector2Array([
		Vector2(14, -14),
		Vector2(30, -10),
		Vector2(38, 0),
		Vector2(30, 10),
		Vector2(14, 14),
		Vector2(8, 0)
	])
	tete.color = Color(0.45, 0.15, 0.08)
	visuel.add_child(tete)
	var museau = Polygon2D.new()
	museau.polygon = PackedVector2Array([
		Vector2(28, -6),
		Vector2(42, -4),
		Vector2(42, 4),
		Vector2(28, 6)
	])
	museau.color = Color(0.75, 0.45, 0.25)
	visuel.add_child(museau)
	for y in [-8, 8]:
		var oeil = Polygon2D.new()
		oeil.polygon = PackedVector2Array([
			Vector2(24, y - 2),
			Vector2(28, y - 2),
			Vector2(28, y + 2),
			Vector2(24, y + 2)
		])
		oeil.color = Color(1, 0.85, 0.2)
		visuel.add_child(oeil)
	for x in [-18, -4, 12]:
		var patte = Polygon2D.new()
		patte.polygon = PackedVector2Array([
			Vector2(x - 4, -18),
			Vector2(x + 4, -18),
			Vector2(x + 4, -10),
			Vector2(x - 4, -10)
		])
		patte.color = Color(0.25, 0.08, 0.05)
		visuel.add_child(patte)
		var patte_bas = patte.duplicate() as Polygon2D
		patte_bas.position = Vector2(0, 28)
		visuel.add_child(patte_bas)

func creer_barre_vie():
	var existant = get_node_or_null("BarreVie")
	if existant != null:
		barre_vie = existant as ProgressBar
		barre_vie.value = vie
		return
	barre_vie = ProgressBar.new()
	barre_vie.name = "BarreVie"
	barre_vie.max_value = MAX_VIE
	barre_vie.value = vie
	barre_vie.show_percentage = false
	barre_vie.position = Vector2(-25, -58)
	barre_vie.size = Vector2(50, 8)
	barre_vie.z_index = 10
	add_child(barre_vie)

func subir_degats(degats, points = 0):
	if mort:
		return
	vie = max(vie - degats, 0)
	Game.ajouter_score(points)
	if barre_vie != null and is_instance_valid(barre_vie):
		barre_vie.value = vie
	stun = 0.25
	if vie <= 0:
		mourir()

func mourir():
	if mort:
		return
	mort = true
	remove_from_group("monstres")
	collision_layer = 0
	collision_mask = 0
	velocity = Vector2.ZERO
	if barre_vie != null and is_instance_valid(barre_vie):
		barre_vie.queue_free()
	if visuel == null:
		queue_free()
		return
	var tween = create_tween()
	tween.set_parallel(true)
	tween.tween_property(visuel, "modulate:a", 0.0, 0.35)
	tween.tween_property(visuel, "scale", Vector2(0.2, 0.2), 0.35)
	tween.finished.connect(queue_free)

func animer(delta):
	if visuel == null:
		return
	if velocity.length() > 10.0:
		visuel.rotation = velocity.angle()
		temps_animation += delta * 8.0
		visuel.position.y = sin(temps_animation) * 2.0
	else:
		visuel.position.y = 0.0

func _physics_process(delta):
	if mort:
		return
	attaque_cooldown = max(attaque_cooldown - delta, 0.0)
	if stun > 0.0:
		stun -= delta
		velocity = velocity.move_toward(Vector2.ZERO, 600.0 * delta)
		move_and_slide()
		return
	var direction = direction_patrouille
	var vitesse = VITESSE_PATROUILLE
	var en_alerte = false
	var joueur = get_tree().get_first_node_in_group("joueur")
	if is_instance_valid(joueur):
		var distance = global_position.distance_to(joueur.global_position)
		if distance < RAYON_VISION:
			en_alerte = true
			direction = (joueur.global_position - global_position).normalized()
			vitesse = VITESSE
			if distance < 42.0 and attaque_cooldown <= 0.0:
				if joueur.has_method("prendre_coup"):
					joueur.prendre_coup()
				attaque_cooldown = 1.0
	if not en_alerte:
		temps_direction -= delta
		if temps_direction <= 0.0:
			direction_patrouille = Vector2.RIGHT.rotated(randf() * TAU)
			temps_direction = randf_range(1.5, 3.5)
		direction = direction_patrouille
	velocity = direction * vitesse
	move_and_slide()
	animer(delta)
