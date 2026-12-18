extends Control

signal completed
signal gameover

@onready var ball: Ball = $Ball

func _ready() -> void:
	ball.game_over.connect(_on_ball_game_over)
	
func _on_ball_game_over(_loser: int) -> void:
	Global.lives -= 1
	await get_tree().create_timer(1.2).timeout
	if Global.lives <= 0:
		gameover.emit()
	else:
		ball.reset_ball()
