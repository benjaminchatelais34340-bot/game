extends Node2D
## LevelController : logique de mission du niveau (atterrissage / crash / score).
## Le script flight_model.gd (physique de vol) est sur le nœud Plane lui-même.

const VY_HARD: float = 150.0  # vitesse verticale au-delà de laquelle on crashe
const VY_OK: float = 120.0    # vitesse verticale max pour un atterrissage valide
const ANGLE_OK: float = 0.35  # angle max du fuselage par rapport à la piste (rad)

@onready var plane: FlightModel = $Plane
@onready var speed_label: Label = $HUD/SpeedLabel
@onready var stall_label: Label = $HUD/StallLabel
@onready var message_label: Label = $HUD/MessageLabel
@onready var ground_top: float = $Ground.global_position.y

var finished: bool = false

func _ready() -> void:
	plane.body_entered.connect(_on_plane_body_entered)
	message_label.text = ""
	stall_label.text = "DÉCROCHAGE !"
	stall_label.hide()

func _process(_delta: float) -> void:
	var speed: float = plane.linear_velocity.length()
	var alt: int = maxi(0, int(ground_top - plane.global_position.y))
	speed_label.text = "Vitesse : %d   Alt : %d" % [speed, alt]
	stall_label.visible = plane.stalled or plane.stall_warning

func _on_plane_body_entered(other: Node) -> void:
	if finished:
		return
	finished = true
	plane.freeze = true
	var vy: float = plane.linear_velocity.y
	var angle: float = absf(wrapf(plane.rotation, -PI, PI))

	if other.is_in_group("landing_zone") and vy <= VY_OK and angle <= ANGLE_OK:
		var stars: int = 1
		if vy <= 45.0 and angle <= 0.12:
			stars = 3
		elif vy <= 90.0:
			stars = 2
		message_label.text = "ATERRISSAGE RÉUSSI !  " + "*".repeat(stars) + "\nR pour recommencer"
		EventBus.landing_scored.emit(clampf(1.0 - vy / VY_OK, 0.0, 1.0), stars)
	elif other.is_in_group("landing_zone"):
		message_label.text = "TROP DUR ! Posé hors des limites.\nR pour recommencer"
		EventBus.plane_crashed.emit("atterrissage trop dur")
		_auto_restart()
	else:
		message_label.text = "CRASH !\nR pour recommencer"
		EventBus.plane_crashed.emit("collision")
		_auto_restart()

func _auto_restart() -> void:
	await get_tree().create_timer(1.5).timeout
	get_tree().reload_current_scene()
