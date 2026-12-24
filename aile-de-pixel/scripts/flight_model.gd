class_name FlightModel
extends RigidBody2D
## FlightModel : physique de vol semi-réaliste paramétrable.
## Portance en v², décrochage à seuil d'angle d'attaque, traînée en v².
## À attacher directement au nœud Plane (RigidBody2D) : _integrate_forces()
## n'est appelé que sur le corps rigide lui-même.
## gravity_scale = 0 dans la scène : la gravité est gérée ici.

@export var thrust_max: float = 950.0       # poussée max (u/s²)
@export var mass_kg: float = 5.0           # pondération des forces
@export var cl_max: float = 2.6            # coefficient de portance
@export var cd: float = 0.0016             # coefficient de traînée
@export var gravity: float = 620.0         # gravité (u/s²)
@export var stall_aoa_deg: float = 17.0    # seuil de décrochage
@export var stall_lift_factor: float = 0.2  # portance résiduelle en décrochage
@export var pitch_speed: float = 2.6       # vitesse de tangage max (rad/s)
@export var start_speed: float = 240.0     # vitesse initiale au lancement

var throttle: float = 0.0     # 0..1 (entrée joueur)
var pitch_input: float = 0.0  # +1 = cabrer, -1 = piquer
var stalled: bool = false
var stall_warning: bool = false

func _ready() -> void:
	linear_velocity = Vector2.RIGHT * start_speed

func _integrate_forces(state: PhysicsDirectBodyState2D) -> void:
	# --- Entrées joueur ---
	throttle = Input.get_action_strength("throttle")
	pitch_input = Input.get_action_strength("pitch_up") - Input.get_action_strength("pitch_down")

	if freeze:
		return

	var fwd: Vector2 = Vector2.from_angle(rotation)
	var v: Vector2 = state.linear_velocity
	var speed: float = v.length()

	# Tangage piloté (rotation à vitesse limitée)
	state.angular_velocity = -pitch_input * pitch_speed

	# Angle d'attaque signé (angle de la vitesse vers le nez)
	var aoa: float = 0.0
	if speed > 5.0:
		aoa = wrapf(fwd.angle() - v.angle(), -PI, PI)

	# Décrochage : seuil d'angle d'attaque à vitesse suffisante
	var aoa_deg: float = absf(rad_to_deg(aoa))
	stalled = aoa_deg > stall_aoa_deg and speed > 60.0
	stall_warning = (not stalled) and aoa_deg > stall_aoa_deg * 0.8 and speed > 80.0

	# Portance : perpendiculaire à la vitesse, proportionnelle à sin(aoa) * v²
	var lift_gain: float = cl_max * speed * speed * sin(aoa)
	if stalled:
		lift_gain *= stall_lift_factor
	var lift: Vector2 = v.orthogonal() * lift_gain

	# Poussée le long du fuselage, traînée opposée à la vitesse, gravité
	var thrust: Vector2 = fwd * throttle * thrust_max
	var drag: Vector2 = -v.normalized() * cd * speed * speed
	var g: Vector2 = Vector2.DOWN * gravity

	state.apply_central_force((thrust + drag + g + lift) * mass_kg)
