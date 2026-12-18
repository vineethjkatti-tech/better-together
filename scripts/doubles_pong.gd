extends Control

signal completed
signal gameover

@onready var ball: Ball = $Ball
@onready var status_label: Label = $StatusLabel

var survival_timer: float = 30.0 # win after 30s
var active: bool = false

func _ready() -> void:
	ball.game_over.connect(_on_ball_game_over)
	active = true
	
func _process(delta: float) -> void:
	if not active or not ball.running:
		return
	survival_timer -= delta
	if status_label:
		status_label.text = "SURVIVE: %d" % ceili(survival_timer)
	if survival_timer <= 0.0:
		active = false
		ball.running = false
		if status_label:
			status_label.text = "CLEAR!"
		Global.score += 100
		await get_tree().create_timer(1.0).timeout
		completed.emit()
		
func _on_ball_game_over(_loser: int) -> void:
	Global.lives -= 1
	await get_tree().create_timer(1.2).timeout
	if Global.lives <= 0:
		gameover.emit()
	else:
		ball.reset_ball()
