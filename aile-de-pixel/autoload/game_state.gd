extends Node
## GameState : registre des actions d'entrée + progression globale.
## Les actions sont créées en code pour rester indépendantes de l'éditeur ;
## les boutons tactiles futurs pourront utiliser Input.action_press().

func _ready() -> void:
	_add_action("pitch_up", [KEY_W, KEY_UP])
	_add_action("pitch_down", [KEY_S, KEY_DOWN])
	_add_action("throttle", [KEY_SPACE, KEY_KP_ENTER])
	_add_action("restart", [KEY_R])
	EventBus.level_started.emit(1)

func _process(_delta: float) -> void:
	if Input.is_action_just_pressed("restart"):
		get_tree().reload_current_scene()

func _add_action(action: String, keycodes: Array) -> void:
	if InputMap.has_action(action):
		return
	InputMap.add_action(action, 0.3)
	for kc in keycodes:
		var ev: InputEventKey = InputEventKey.new()
		ev.physical_keycode = kc
		InputMap.action_add_event(action, ev)
