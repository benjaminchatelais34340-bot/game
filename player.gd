extends CharacterBody2D

const SPEED = 200
const VITESSE_BOOST = 600.0
const DUREE_BOOST = 0.35

var invincible = false
var direction_tactile = Vector2.ZERO
var tactile_origin = Vector2.ZERO
var tactile_actif = false
var boost_timer = 0.0
var derniere_direction = Vector2.ZERO
var sprite_anime: Sprite2D
var temps_animation = 0.0

func _ready():
	add_to_group("joueur")
	position = Game.position_depart()
	creer_camera()
	for enfant in get_children():
		if enfant is Sprite2D:
			enfant.queue_free()
		elif enfant is CollisionShape2D:
			enfant.scale = Vector2(1.2, 1.2)
	creer_sprite_anime()

func creer_sprite_anime():
	sprite_anime = Sprite2D.new()
	sprite_anime.texture = load("res://assets/bouledogue_360_spritesheet.png") as Texture2D
	sprite_anime.hframes = 3
	sprite_anime.vframes = 8
	sprite_anime.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite_anime.scale = Vector2(0.5, 0.5)
	sprite_anime.frame = 21
	add_child(sprite_anime)

func creer_camera():
	var camera = Camera2D.new()
	camera.position_smoothing_enabled = true
	camera.position_smoothing_speed = 5.0
	camera.limit_left = 0
	camera.limit_top = 0
	camera.limit_right = Game.largeur_map()
	camera.limit_bottom = Game.hauteur_map()
	add_child(camera)
	camera.make_current()

func animer_buldog(delta):
	if sprite_anime == null:
		return
	if velocity.length() > 10:
		temps_animation += delta
		var ligne = 1
		var nb_frames = 3
		if abs(velocity.x) > abs(velocity.y):
			if velocity.x < 0:
				ligne = 6
				nb_frames = 2
		else:
			ligne = 4 if velocity.y < 0 else 7
		var colonne = int(temps_animation * 8.0) % nb_frames
		sprite_anime.frame = ligne * 3 + colonne
	else:
		temps_animation = 0.0
		sprite_anime.frame = 21

func _physics_process(delta):
	var direction = Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	if direction == Vector2.ZERO:
		direction = direction_tactile
	if direction != Vector2.ZERO:
		derniere_direction = direction.normalized()
	if boost_timer > 0:
		boost_timer -= delta
		velocity = derniere_direction * VITESSE_BOOST
		if not invincible:
			modulate = Color(0.6, 0.85, 1.0)
	else:
		velocity = direction * SPEED
		if not invincible:
			modulate = Color.WHITE
	move_and_slide()
	animer_buldog(delta)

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
	Game.vies -= 1
	get_tree().get_first_node_in_group("main").mettre_a_jour_vies()
	if Game.vies <= 0:
		get_tree().get_first_node_in_group("main").game_over()
		return
	position = Game.position_depart()
	modulate.a = 0.5
	await get_tree().create_timer(2.0).timeout
	modulate.a = 1.0
	invincible = false
