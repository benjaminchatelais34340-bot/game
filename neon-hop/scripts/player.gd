extends CharacterBody2D

signal died

@export var gravity := 2400.0
@export var jump_force := -900.0

const START_POS := Vector2(120, 836)

var alive := false


func _unhandled_input(event: InputEvent) -> void:
	if not alive:
		return
	if (event is InputEventScreenTouch or event is InputEventMouseButton) and event.pressed:
		_jump()
	elif event is InputEventKey and event.pressed and event.keycode == KEY_SPACE:
		_jump()


func _jump() -> void:
	if is_on_floor():
		velocity.y = jump_force


func _physics_process(delta: float) -> void:
	if not alive:
		return
	velocity.y += gravity * delta
	move_and_slide()
	if position.y > 1100:
		die()


func die() -> void:
	if not alive:
		return
	alive = false
	died.emit()


func reset() -> void:
	alive = true
	position = START_POS
	velocity = Vector2.ZERO
