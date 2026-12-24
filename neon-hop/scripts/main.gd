extends Node2D

## Boucle de jeu principale : menu -> partie -> game over.
## Monetisation : video recompensee pour continuer, interstitiel toutes les 3 parties, banniere.

const GROUND_Y := 860.0
const SPEED_START := 280.0
const SPEED_PER_POINT := 0.9
const SPAWN_START := 1.5
const SPAWN_MIN := 0.65
const INTERSTITIAL_EVERY := 3

@onready var player: CharacterBody2D = $Player
@onready var hud: CanvasLayer = $HUD
@onready var spawn_timer: Timer = $SpawnTimer

var state := "menu"  # "menu" | "playing" | "gameover"
var score := 0
var best := 0
var runs := 0
var reward_available := true
var obstacles: Array[Area2D] = []


func _ready() -> void:
	best = Save.load_best()
	hud.set_best(best)
	hud.play_pressed.connect(start_run)
	hud.menu_pressed.connect(show_menu)
	hud.reward_pressed.connect(on_reward_pressed)
	spawn_timer.timeout.connect(spawn_obstacle)
	player.died.connect(on_player_died)
	show_menu()


func _process(delta: float) -> void:
	if state != "playing":
		return
	score += int(delta * 12)
	hud.set_score(score)
	var speed := SPEED_START + score * SPEED_PER_POINT
	var to_remove: Array[Area2D] = []
	for ob in obstacles:
		ob.position.x -= speed * delta
		if ob.position.x < -80:
			to_remove.append(ob)
	for ob in to_remove:
		obstacles.erase(ob)
		ob.queue_free()
	spawn_timer.wait_time = maxf(SPAWN_MIN, SPAWN_START - score * 0.004)


func start_run() -> void:
	runs += 1
	score = 0
	reward_available = true
	state = "playing"
	clear_obstacles()
	player.reset()
	hud.set_score(0)
	hud.hide_panels()
	spawn_timer.start()


func spawn_obstacle() -> void:
	if state != "playing":
		return
	var h := randf_range(40.0, 140.0)
	var w := randf_range(30.0, 60.0)
	var area := Area2D.new()
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(w, h)
	shape.shape = rect
	area.add_child(shape)
	var vis := ColorRect.new()
	vis.size = Vector2(w, h)
	vis.position = Vector2(-w / 2.0, -h)
	vis.color = Color(1.0, 0.3, 0.4)
	area.add_child(vis)
	area.position = Vector2(600, GROUND_Y - h / 2.0)
	area.body_entered.connect(on_obstacle_hit)
	add_child(area)
	obstacles.append(area)


func on_obstacle_hit(body: Node2D) -> void:
	if body == player and state == "playing":
		player.die()


func on_player_died() -> void:
	state = "gameover"
	spawn_timer.stop()
	if score > best:
		best = score
		Save.save_best(best)
		hud.set_best(best)
	hud.show_gameover(score, reward_available)
	if runs % INTERSTITIAL_EVERY == 0:
		Ads.request_midgame()
	Ads.show_banner()


func on_reward_pressed() -> void:
	if not reward_available or state != "gameover":
		return
	reward_available = false
	Ads.reward_granted.connect(on_reward_granted, CONNECT_ONE_SHOT)
	Ads.reward_failed.connect(on_reward_failed, CONNECT_ONE_SHOT)
	Ads.request_rewarded()


func on_reward_granted() -> void:
	clear_obstacles()
	player.reset()
	state = "playing"
	hud.hide_panels()
	spawn_timer.start()


func on_reward_failed() -> void:
	hud.show_gameover(score, false)


func show_menu() -> void:
	state = "menu"
	spawn_timer.stop()
	clear_obstacles()
	player.reset()
	player.alive = false
	hud.show_menu()


func clear_obstacles() -> void:
	for ob in obstacles:
		ob.queue_free()
	obstacles.clear()
