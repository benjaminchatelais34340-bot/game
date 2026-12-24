class_name Plane
extends CharacterBody2D
## L'avion, vu de côté, contrôlé directement en position :
## les touches déplacent l'avion à l'écran (4 directions).
## Le jeu détecte le contact avec le sol ou la piste via move_and_slide().

signal touched_surface(surface: Node, vertical_speed: float)

@export var move_speed: float = 260.0   # vitesse de déplacement (px/s)
@export var min_x: float = 60.0         # limites de la zone de jeu
@export var max_x: float = 1220.0
@export var min_y: float = 60.0
@export var max_y: float = 590.0

var controls_enabled: bool = true
var vertical_speed: float = 0.0

func _physics_process(_delta: float) -> void:
	var input: Vector2 = Vector2.ZERO
	if controls_enabled:
		input = Input.get_vector("move_left", "move_right", "move_up", "move_down")

	velocity = input * move_speed
	vertical_speed = velocity.y

	# Inclinaison visuelle : le nez suit le déplacement vertical
	var target_rot: float = input.y * 0.30
	rotation = lerp_angle(rotation, target_rot, 0.25)

	move_and_slide()

	# Garde l'avion dans la zone visible
	global_position.x = clampf(global_position.x, min_x, max_x)
	global_position.y = clampf(global_position.y, min_y, max_y)

	# Signale le contact avec le sol ou la piste
	for i in range(get_slide_collision_count()):
		var col: KinematicCollision2D = get_slide_collision(i)
		var other: Object = col.get_collider()
		if other is Node:
			touched_surface.emit(other as Node, vertical_speed)
