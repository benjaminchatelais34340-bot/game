extends CanvasLayer

signal play_pressed
signal menu_pressed
signal reward_pressed

@onready var score_label: Label = $ScoreLabel
@onready var best_label: Label = $BestLabel
@onready var menu_panel: PanelContainer = $MenuPanel
@onready var gameover_panel: PanelContainer = $GameOverPanel
@onready var gameover_label: Label = $GameOverPanel/VBox/GameOverLabel
@onready var reward_button: Button = $GameOverPanel/VBox/RewardButton


func _ready() -> void:
	$MenuPanel/VBox/PlayButton.pressed.connect(func(): play_pressed.emit())
	$GameOverPanel/VBox/MenuButton.pressed.connect(func(): menu_pressed.emit())
	reward_button.pressed.connect(func(): reward_pressed.emit())


func set_score(value: int) -> void:
	score_label.text = str(value)


func set_best(value: int) -> void:
	best_label.text = "Record : " + str(value)


func show_menu() -> void:
	menu_panel.visible = true
	gameover_panel.visible = false


func show_gameover(score: int, can_reward: bool) -> void:
	menu_panel.visible = false
	gameover_panel.visible = true
	gameover_label.text = "Perdu ! Score : " + str(score)
	reward_button.visible = can_reward


func hide_panels() -> void:
	menu_panel.visible = false
	gameover_panel.visible = false
