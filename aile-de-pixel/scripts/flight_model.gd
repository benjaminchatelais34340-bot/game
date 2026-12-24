class_name FlightModel
extends RigidBody2D
## Physique de vol semi-réaliste. À attacher au nœud Plane (RigidBody2D).
## gravity_scale = 0 dans la scène : la gravité est gérée ici.
## Tuning pensé pour un vol plané stable au départ (240 u/s, nez légèrement levé).

@export var thrust_max: float = 700.0       # poussée max (u/s²)
@export var mass_kg: float = 5.0           # pondération des forces
@export var cl_max: float = 0.16           # portance : à 240 u/s et 5° → ~740 (≈ gravité)
@export var cd: float = 0.0025             # traînée (vitesse max ≈ 530 en plein gaz)
@export var gravity: float = 620.0         # gravité (u/s²)
@export var stall_aoa_deg: float = 17.0    # seuil de décrochage
@export var stall_lift_factor: float = 0.2  # portance résiduelle en décrochage
@export var pitch_speed: float = 1.8       # tangage max (rad/s)
@export var assist_strength: float = 1.5   # réaligne le nez sur la trajectoire (0 = off)
@export var start_speed: float = 240.0     # vitesse initiale

var throttle: float = 0.0
var pitch_input: float = 0.0
var stalled: bool = false
var stall_warning: bool = false

func _ready() -> void:
	linear_velocity = Vector2.RIGHT * start_speed

func _integrate_forces(state: PhysicsDirectBodyState2D) -> void:
	throttle = Input.get_action_strength("throttle")
	pitch_input = Input.get_action_strength("pitch_up") - Input.get_action_strength("pitch_down")

	if freeze:
		return

	var fwd: Vector2 = Vector2.from_angle(rotation)
	var v: Vector2 = state.linear_velocity
	var speed: float = v.length()

	# Tangage : entrée joueur + assistance douce sans entrée
	var angular: float = -pitch_input * pitch_speed
	if speed > 20.0 and absf(pitch_input) < 0.01 and assist_strength > 0.0:
		var diff: float = wrapf(v.angle() - rotation, -PI, PI)
		angular += clampf(diff * assist_strength, -1.5, 1.5)
	state.angular_velocity = angular

	# Angle d'attaque signé
	var aoa: float = 0.0
	if speed > 5.0:
		aoa = wrapf(fwd.angle() - v.angle(), -PI, PI)
	var aoa_deg: float = absf(rad_to_deg(aoa))
	stalled = aoa_deg > stall_aoa_deg and speed > 60.0
	stall_warning = (not stalled) and aoa_deg > stall_aoa_deg * 0.8 and speed > 80.0

	# Portance perpendiculaire à la vitesse, en sin(aoa) * v²
	var lift_gain: float = cl_max * speed * speed * sin(aoa)
	if stalled:
		lift_gain *= stall_lift_factor
	var lift: Vector2 = v.orthogonal().normalized() * lift_gain

	var thrust: Vector2 = fwd * throttle * thrust_max
	var drag: Vector2 = -v.normalized() * cd * speed * speed
	var g: Vector2 = Vector2.DOWN * gravity

	state.apply_central_force((thrust + drag + g + lift) * mass_kg)
