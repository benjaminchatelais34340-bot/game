extends CanvasLayer

signal direction_changed(dir: Vector2i)
signal bombe_pressed

var dir := Vector2i.ZERO
var touch_id := -1
var centre := Vector2(180, 545)
var rayon := 95.0
var joystick: Control
var bouton: Button

func _ready() -> void:
	joystick = Control.new()
	joystick.set_anchors_preset(Control.PRESET_FULL_RECT)
	joystick.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(joystick)
	joystick.draw.connect(_dessiner_joystick)
	joystick.gui_input.connect(_on_joystick_input)
	bouton = Button.new()
	bouton.text = "BOMBE"
	bouton.position = Vector2(1060, 560)
	bouton.size = Vector2(190, 120)
	bouton.add_theme_font_size_override("font_size", 34)
	bouton.pressed.connect(func(): bombe_pressed.emit())
	add_child(bouton)

func _dessiner_joystick() -> void:
	joystick.draw_circle(centre, rayon, Color(0.2, 0.22, 0.28, 0.7))
	joystick.draw_arc(centre, rayon, 0, TAU, 64, Color(0.5, 0.55, 0.65, 0.9), 4.0)
	var pos_knob := centre
	if touch_id >= 0:
		var d: Vector2 = _delta_joystick()
		pos_knob = centre + d
	joystick.draw_circle(pos_knob, 42.0, Color(0.85, 0.85, 0.9, 0.85))

func _delta_joystick() -> Vector2:
	return Vector2.ZERO

var dernier_delta := Vector2.ZERO

func _on_joystick_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed and touch_id < 0:
			touch_id = event.index
			dernier_delta = Vector2.ZERO
			_mettre_a_jour(event.position)
		elif not event.pressed and event.index == touch_id:
			touch_id = -1
			dir = Vector2i.ZERO
			dernier_delta = Vector2.ZERO
			direction_changed.emit(dir)
			joystick.queue_redraw()
	elif event is InputEventScreenDrag and event.index == touch_id:
		_mettre_a_jour(event.position)

func _mettre_a_jour(p: Vector2) -> void:
	var d := p - centre
	if d.length() > rayon:
		d = d.normalized() * rayon
	dernier_delta = d
	joystick.queue_redraw()
	if d.length() < 18.0:
		if dir != Vector2i.ZERO:
			dir = Vector2i.ZERO
			direction_changed.emit(dir)
		return
	var nouveau := Vector2i.ZERO
	if absf(d.x) >= absf(d.y):
		nouveau = Vector2i(1 if d.x > 0 else -1, 0)
	else:
		nouveau = Vector2i(0, 1 if d.y > 0 else -1)
	if nouveau != dir:
		dir = nouveau
		direction_changed.emit(dir)
