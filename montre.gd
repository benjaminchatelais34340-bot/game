extends CharacterBody2D

const VITESSE = 110.0
const VITESSE_PATROUILLE = 55.0
const RAYON_VISION = 420.0
const MAX_VIE = 3
const PORTEE_ATTAQUE = 54.0
const TEXTURE_MARCHE = preload("res://assets/dogs8/zombie_walk.png")

var stun = 0.0
var vie = MAX_VIE
var barre_vie: ProgressBar
var visuel: Node2D
var sprite_zombie: Sprite2D
var direction_patrouille = Vector2.RIGHT
var derniere_direction = Vector2.DOWN
var temps_direction = 0.0
var temps_animation = 0.0
var temps_idle = 0.0
var attaque_cooldown = 0.0
var mort = false

func _ready():
	add_to_group("monstres")
	collision_layer = 2
	collision_mask = 1
	for enfant in get_children():
		if enfant is Sprite2D and enfant.name != "Visuel":
			enfant.visible = false
	creer_ombre()
	creer_visuel()
	creer_barre_vie()
	direction_patrouille = Vector2.RIGHT.rotated(randf() * TAU)
	temps_direction = randf_range(1.5, 3.5)

func creer_ombre():
	if get_node_or_null("Ombre") != null:
		return
	var ombre = Polygon2D.new()
	ombre.name = "Ombre"
	var points = PackedVector2Array()
	for i in range(16):
		points.append(Vector2(cos(i * TAU / 16.0) * 23.0, sin(i * TAU / 16.0) * 9.0))
	ombre.polygon = points
	ombre.color = Color(0.02, 0.05, 0.06, 0.28)
	ombre.position = Vector2(3, 20)
	ombre.z_index = -1
	add_child(ombre)

func texture_direction(ligne: int, image: int) -> Texture2D:
	return TEXTURE_MARCHE

func configurer_sprite():
	if sprite_zombie == null:
		return
	sprite_zombie.texture = TEXTURE_MARCHE
	sprite_zombie.hframes = 4
	sprite_zombie.vframes = 8
	sprite_zombie.frame_coords = Vector2i(0, 4)
	sprite_zombie.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite_zombie.scale = Vector2(2.0, 2.0)

func creer_visuel():
	var existant = get_node_or_null("Visuel")
	if existant is Sprite2D:
		visuel = existant
		sprite_zombie = existant
		configurer_sprite()
		return
	visuel = Sprite2D.new()
	visuel.name = "Visuel"
	sprite_zombie = visuel as Sprite2D
	add_child(visuel)
	configurer_sprite()

func style_barre(couleur: Color, bord: Color) -> StyleBoxFlat:
	var style = StyleBoxFlat.new()
	style.bg_color = couleur
	style.border_color = bord
	style.border_width_left = 2
	style.border_width_top = 2
	style.border_width_right = 2
	style.border_width_bottom = 2
	return style

func creer_barre_vie():
	if barre_vie == null:
		var existant = get_node_or_null("BarreVie")
		if existant is ProgressBar:
			barre_vie = existant
		if barre_vie == null:
			barre_vie = ProgressBar.new()
			barre_vie.name = "BarreVie"
			add_child(barre_vie)
	barre_vie.max_value = MAX_VIE
	barre_vie.show_percentage = false
	barre_vie.position = Vector2(-28, -56)
	barre_vie.size = Vector2(56, 10)
	barre_vie.z_index = 20
	barre_vie.mouse_filter = Control.MOUSE_FILTER_IGNORE
	barre_vie.add_theme_stylebox_override("background", style_barre(Color(0.04, 0.08, 0.10, 0.95), Color(0.75, 0.85, 0.65)))
	barre_vie.add_theme_stylebox_override("fill", style_barre(Color(0.35, 0.85, 0.35), Color(0.10, 0.25, 0.12)))
	actualiser_barre_vie()

func actualiser_barre_vie():
	if barre_vie != null and is_instance_valid(barre_vie):
		barre_vie.value = vie
		if barre_vie.get_meta("derniere_vie", -1) == vie:
			return
		barre_vie.set_meta("derniere_vie", vie)
		var couleur = Color(0.95, 0.65, 0.25) if vie == 1 else Color(0.35, 0.85, 0.35)
		barre_vie.add_theme_stylebox_override("fill", style_barre(couleur, Color(0.10, 0.25, 0.12)))

func subir_degats(degats, points = 0):
	if mort:
		return
	vie = max(vie - degats, 0)
	Game.ajouter_score(points)
	actualiser_barre_vie()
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
	if sprite_zombie == null:
		return
	var en_mouvement = velocity.length() > 10.0
	if en_mouvement:
		var direction_cible = velocity.normalized()
		if derniere_direction == Vector2.ZERO:
			derniere_direction = direction_cible
		else:
			derniere_direction = derniere_direction.lerp(direction_cible, clampf(delta * 8.0, 0.0, 1.0)).normalized()
		temps_animation += delta
	else:
		temps_idle += delta
	var direction = derniere_direction
	if direction == Vector2.ZERO:
		direction = Vector2.DOWN
	var angle = direction.angle()
	var ligne = wrapi(int(round((angle + PI / 2.0) / (PI / 4.0))), 0, 8)
	var image = int(temps_animation * 8.0) % 4 if en_mouvement else 0
	configurer_sprite()
	sprite_zombie.frame_coords = Vector2i(image, ligne)
	sprite_zombie.position.y = 0.0 if en_mouvement else sin(temps_idle * 3.0) * 1.0

func _physics_process(delta):
	if mort:
		return
	actualiser_barre_vie()
	attaque_cooldown = max(attaque_cooldown - delta, 0.0)
	if stun > 0.0:
		stun -= delta
		velocity = velocity.move_toward(Vector2.ZERO, 600.0 * delta)
		move_and_slide()
		animer(delta)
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
			if distance < PORTEE_ATTAQUE and attaque_cooldown <= 0.0 and not joueur.invincible:
				if joueur.has_method("prendre_coup"):
					joueur.prendre_coup()
					attaque_cooldown = 0.9
	if not en_alerte:
		temps_direction -= delta
		if temps_direction <= 0.0:
			direction_patrouille = Vector2.RIGHT.rotated(randf() * TAU)
			temps_direction = randf_range(1.5, 3.5)
		direction = direction_patrouille
	velocity = velocity.move_toward(direction * vitesse, 500.0 * delta)
	move_and_slide()
	animer(delta)
