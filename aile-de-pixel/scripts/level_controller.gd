extends Node2D
## LevelController : objectif, contact piste/sol, score, redémarrage.

const VY_OK: float = 140.0  # vitesse verticale max pour un poser en douceur

@onready var plane: Plane = $Plane
@onready var info_label: Label = $HUD/InfoLabel
@onready var distance_label: Label = $HUD/DistanceLabel
@onready var message_label: Label = $HUD/MessageLabel
@onready var objective_label: Label = $HUD/ObjectiveLabel
@onready var landing_zone: Node2D = $LandingZone
@onready var ground_top: float = $Ground.global_position.y

var finished: bool = false

func _ready() -> void:
	plane.touched_surface.connect(_on_touched_surface)
	message_label.text = ""
	get_tree().create_timer(6.0).timeout.connect(_hide_objective)

func _hide_objective() -> void:
	objective_label.hide()

func _process(_delta: float) -> void:
	var alt_m: int = maxi(0, int((ground_top - plane.global_position.y) / 10.0))
	info_label.text = "Altitude : %d m" % alt_m
	var dx: float = landing_zone.global_position.x - plane.global_position.x
	var dist_m: int = int(absf(dx) / 10.0)
	if dx > 0.0:
		distance_label.text = "Piste → %d m" % dist_m
	else:
		distance_label.text = "← Piste %d m" % dist_m

func _on_touched_surface(surface: Node, vy: float) -> void:
	if finished:
		return
	finished = true
	plane.controls_enabled = false
	objective_label.hide()

	if surface.is_in_group("landing_zone") and absf(vy) <= VY_OK:
		var stars: int = 1
		if absf(vy) <= 40.0:
			stars = 3
		elif absf(vy) <= 90.0:
			stars = 2
		message_label.text = "BIEN POSÉ !  " + "*".repeat(stars) + "\nR pour recommencer"
		EventBus.landing_scored.emit(1.0 - absf(vy) / VY_OK, stars)
	elif surface.is_in_group("landing_zone"):
		message_label.text = "TROP BRUTAL !\nPose l'avion plus doucement."
		EventBus.plane_crashed.emit("atterrissage trop dur")
		_auto_restart()
	else:
		message_label.text = "CRASH !\nVise la PISTE grise."
		EventBus.plane_crashed.emit("collision avec le sol")
		_auto_restart()

func _auto_restart() -> void:
	await get_tree().create_timer(1.5).timeout
	get_tree().reload_current_scene()
