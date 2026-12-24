extends Node2D
## LevelController : atterrissage scoré, crash, redémarrage.

const VY_OK: float = 140.0    # vitesse verticale max pour un atterrissage valide
const ANGLE_OK: float = 0.45  # angle max du fuselage par rapport à la piste (rad)

@onready var plane: FlightModel = $Plane
@onready var speed_label: Label = $HUD/SpeedLabel
@onready var stall_label: Label = $HUD/StallLabel
@onready var message_label: Label = $HUD/MessageLabel
@onready var ground_top: float = $Ground.global_position.y
@onready var landing_zone: Node2D = $LandingZone
@onready var distance_label: Label = $HUD/DistanceLabel
@onready var objective_label: Label = $HUD/ObjectiveLabel

var finished: bool = false

func _ready() -> void:
	plane.body_entered.connect(_on_plane_body_entered)
	message_label.text = ""
	stall_label.text = "DÉCROCHAGE !"
	stall_label.hide()
	get_tree().create_timer(6.0).timeout.connect(_hide_objective)

func _hide_objective() -> void:
	objective_label.hide()

func _process(_delta: float) -> void:
	var speed: float = plane.linear_velocity.length()
	var alt_m: int = maxi(0, int((ground_top - plane.global_position.y) / 10.0))
	speed_label.text = "Vitesse : %d    Altitude : %d m" % [int(speed), alt_m]
	stall_label.visible = plane.stalled or plane.stall_warning
	var dx: float = landing_zone.global_position.x - plane.global_position.x
	var dist_m: int = int(absf(dx) / 10.0)
	if dx > 0.0:
		distance_label.text = "Piste → %d m" % dist_m
	else:
		distance_label.text = "← Piste %d m" % dist_m

func _on_plane_body_entered(other: Node) -> void:
	if finished:
		return
	finished = true
	objective_label.hide()
	plane.freeze = true
	var vy: float = plane.linear_velocity.y
	var angle: float = absf(wrapf(plane.rotation, -PI, PI))

	if other.is_in_group("landing_zone") and vy <= VY_OK and angle <= ANGLE_OK:
		var stars: int = 1
		if vy <= 50.0 and angle <= 0.15:
			stars = 3
		elif vy <= 100.0:
			stars = 2
		message_label.text = "ATERRISSAGE RÉUSSI !  " + "*".repeat(stars) + "\nR pour recommencer"
		EventBus.landing_scored.emit(clampf(1.0 - vy / VY_OK, 0.0, 1.0), stars)
	elif other.is_in_group("landing_zone"):
		message_label.text = "TROP DUR !\nR pour recommencer"
		EventBus.plane_crashed.emit("atterrissage trop dur")
		_auto_restart()
	else:
		message_label.text = "CRASH !\nR pour recommencer"
		EventBus.plane_crashed.emit("collision")
		_auto_restart()

func _auto_restart() -> void:
	await get_tree().create_timer(1.5).timeout
	get_tree().reload_current_scene()
