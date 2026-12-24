extends CharacterBody2D

const SPEED = 200.0
const VITESSE_BOOST = 600.0
const DUREE_BOOST = 0.35
const ACCELERATION = 1500.0
const DECELERATION = 1900.0
const TEXTURE_MARCHE = preload("res://assets/dogs8/hero_32_directions.png")
const TEXTURE_ACTIONS = preload("res://assets/dogs8/hero_actions.png")

var invincible = false
var direction_tactile = Vector2.ZERO
var tactile_origin = Vector2.ZERO
var tactile_actif = false
var boost_timer = 0.0
var ralenti = 0.0
var derniere_direction = Vector2.ZERO
var direction_animation = Vector2.DOWN
var sprite_anime: Sprite2D
var camera: Camera2D
var temps_animation = 0.0
var temps_idle = 0.0
var action_en_cours = false
var action_type = ""
var temps_action = 0.0
var prochaine_action = 4.0
var temps_poussiere = 0.0

func _ready():
	add_to_group("joueur")
	collision_layer = 1
	collision_mask = 3
	position = Game.position_depart()
	creer_camera()
	for enfant in get_children():
		if enfant is Sprite2D:
			enfant.queue_free()
		elif enfant is CollisionShape2D:
			enfant.scale = Vector2(1.2, 1.2)
	creer_ombre()
	creer_sprite_anime()

func creer_ombre():
	var ombre = Polygon2D.new()
	var points = PackedVector2Array()
	for i in range(16):
		points.append(Vector2(cos(i * TAU / 16.0) * 25.0, sin(i * TAU / 16.0) * 10.0))
	ombre.polygon = points
	ombre.color = Color(0.02, 0.05, 0.06, 0.28)
	ombre.position = Vector2(4, 22)
	ombre.z_index = -1
	add_child(ombre)

func texture_direction(ligne: int, image: int) -> Texture2D:
	return TEXTURE_MARCHE

func configurer_texture_marche():
	sprite_anime.texture = TEXTURE_MARCHE
	sprite_anime.hframes = 32
	sprite_anime.vframes = 5

func direction_vers_colonne(direction: Vector2) -> int:
	if direction == Vector2.ZERO:
		return 0
	var angle = direction.angle()
	return wrapi(int(round((PI / 2.0 - angle) / (TAU / 32.0))), 0, 32)

func configurer_texture_actions():
	sprite_anime.texture = TEXTURE_ACTIONS
	sprite_anime.hframes = 8
	sprite_anime.vframes = 1
	sprite_anime.frame_coords = Vector2i(0, 0)

func creer_sprite_anime():
	sprite_anime = Sprite2D.new()
	configurer_texture_marche()
	sprite_anime.frame_coords = Vector2i(0, 0)
	sprite_anime.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite_anime.scale = Vector2(2.0, 2.0)
	add_child(sprite_anime)

func creer_camera():
	camera = Camera2D.new()
	camera.position_smoothing_enabled = true
	camera.position_smoothing_speed = 5.0
	camera.limit_left = 0
	camera.limit_top = 0
	camera.limit_right = Game.largeur_map()
	camera.limit_bottom = Game.hauteur_map()
	camera.zoom = Vector2.ONE
	add_child(camera)
	camera.make_current()

func animer_buldog(delta):
	if sprite_anime == null:
		return
	var en_mouvement = velocity.length() > 10.0
	if en_mouvement:
		action_en_cours = false
		temps_action = 0.0
		prochaine_action = randf_range(3.0, 6.0)
		temps_idle = 0.0
		var direction_cible = velocity.normalized()
		if direction_animation == Vector2.ZERO:
			direction_animation = direction_cible
		else:
			direction_animation = direction_animation.lerp(direction_cible, clampf(delta * 10.0, 0.0, 1.0)).normalized()
		temps_animation += delta
	else:
		temps_idle += delta
		if action_en_cours:
			temps_action -= delta
		else:
			prochaine_action -= delta
			if prochaine_action <= 0.0:
				action_en_cours = true
				temps_action = 1.1
				action_type = ["aboie", "gratte", "regarde"][randi() % 3]
	var direction = direction_animation
	if direction == Vector2.ZERO:
		direction = Vector2.DOWN
	var colonne = direction_vers_colonne(direction)
	if en_mouvement:
		configurer_texture_marche()
		var cadence = 10.0 + velocity.length() / 100.0
		var image = 1 + int(temps_animation * cadence) % 4
		sprite_anime.frame_coords = Vector2i(colonne, image)
		sprite_anime.position.y = -abs(sin(temps_animation * 14.0)) * 2.0
		sprite_anime.rotation = sin(temps_animation * 14.0) * 0.025
		temps_poussiere -= delta
		if temps_poussiere <= 0.0:
			temps_poussiere = 0.06 if boost_timer > 0.0 else 0.10
			creer_poussiere()
	elif action_en_cours:
		configurer_texture_actions()
		var action_frame = 0
		match action_type:
			"aboie":
				action_frame = 6 + int(temps_idle * 10.0) % 2
			"gratte":
				action_frame = 4 + int(temps_idle * 10.0) % 2
			_:
				action_frame = 2 + int(temps_idle * 4.0) % 2
		sprite_anime.frame_coords = Vector2i(action_frame, 0)
		sprite_anime.position.y = 0.0
		sprite_anime.rotation = 0.0
		if temps_action <= 0.0:
			action_en_cours = false
			prochaine_action = randf_range(4.0, 7.0)
	else:
		configurer_texture_marche()
		sprite_anime.frame_coords = Vector2i(colonne, 0)
		sprite_anime.position.y = sin(temps_idle * 3.0) * 1.0
		sprite_anime.rotation = 0.0

func creer_poussiere():
	var parent = get_parent()
	if parent == null or not (parent is Node2D):
		return
	var particule = Polygon2D.new()
	var taille = randf_range(2.0, 4.0)
	particule.polygon = PackedVector2Array([
		Vector2(-taille, -taille),
		Vector2(taille, -taille),
		Vector2(taille, taille),
		Vector2(-taille, taille)
	])
	particule.color = Color(0.72, 0.62, 0.45, 0.45)
	particule.z_index = -1
	parent.add_child(particule)
	particule.global_position = global_position - direction_animation * 24.0 + Vector2(randf_range(-8, 8), randf_range(-4, 8))
	var destination = particule.global_position - direction_animation * 18.0 + Vector2(0, -8)
	var tween = create_tween()
	tween.set_parallel(true)
	tween.tween_property(particule, "global_position", destination, 0.35)
	tween.tween_property(particule, "modulate:a", 0.0, 0.35)
	tween.finished.connect(particule.queue_free)

func actualiser_camera(delta):
	if camera == null:
		return
	var en_mouvement = velocity.length() > 40.0
	var zoom_cible = Vector2(0.88, 0.88) if en_mouvement else Vector2.ONE
	camera.zoom = camera.zoom.lerp(zoom_cible, clampf(delta * 4.0, 0.0, 1.0))
	var offset_cible = (direction_animation * 24.0 + Vector2(0, 12.0)) if en_mouvement else Vector2(0, 12.0)
	camera.offset = camera.offset.lerp(offset_cible, clampf(delta * 3.0, 0.0, 1.0))

func _physics_process(delta):
	if ralenti > 0.0:
		ralenti = max(ralenti - delta, 0.0)
	var direction = Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	if direction == Vector2.ZERO:
		direction = direction_tactile
	if direction.length() > 0.1:
		derniere_direction = direction.normalized()
	if boost_timer > 0.0:
		boost_timer -= delta
		if derniere_direction == Vector2.ZERO:
			derniere_direction = Vector2.RIGHT
		velocity = derniere_direction * VITESSE_BOOST
		if not invincible:
			modulate = Color(0.6, 0.85, 1.0)
	else:
		var multiplicateur = 0.45 if ralenti > 0.0 else 1.0
		var vitesse_cible = direction * SPEED * multiplicateur
		var cadence = ACCELERATION if vitesse_cible.length() > 0.1 else DECELERATION
		velocity = velocity.move_toward(vitesse_cible, cadence * delta)
		if not invincible:
			modulate = Color.WHITE
	move_and_slide()
	animer_buldog(delta)
	actualiser_camera(delta)

func _unhandled_input(event):
	if event.is_action_pressed("ui_cancel"):
		var main = get_tree().get_first_node_in_group("main")
		if main != null and main.has_method("basculer_pause"):
			main.basculer_pause()

func _input(event):
	if event is InputEventScreenTouch:
		gerer_deplacement(event.pressed, event.position)
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		gerer_deplacement(event.pressed, event.position)
	elif (event is InputEventScreenDrag or event is InputEventMouseMotion) and tactile_actif:
		var diff = event.position - tactile_origin
		var longueur = diff.length()
		if longueur > 10:
			direction_tactile = diff.normalized() * min(longueur / 100.0, 1.0)

func gerer_deplacement(presse, position):
	if presse:
		tactile_origin = position
		tactile_actif = true
		direction_tactile = Vector2.ZERO
	else:
		tactile_actif = false
		direction_tactile = Vector2.ZERO

func activer_boost():
	boost_timer = DUREE_BOOST
	if derniere_direction == Vector2.ZERO:
		derniere_direction = Vector2.RIGHT
	print("Propulsion !")

func prendre_coup():
	if invincible:
		return
	invincible = true
	Game.vies = max(Game.vies - 1, 0)
	var main = get_tree().get_first_node_in_group("main")
	if main != null and main.has_method("mettre_a_jour_vies"):
		main.mettre_a_jour_vies()
	if Game.vies <= 0:
		if main != null and main.has_method("game_over"):
			main.game_over()
		return
	position = Game.position_depart()
	modulate.a = 0.5
	await get_tree().create_timer(2.0).timeout
	modulate.a = 1.0
	invincible = false
