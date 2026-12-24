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
	if Net.is_guest_online():
		return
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
	Global.lose_life()
	await get_tree().create_timer(1.2).timeout
	if Global.lives <= 0:
		gameover.emit()
	else:
		ball.reset_ball()

func get_snapshot() -> Dictionary:
	return {
		"active": active,
		"survival_timer": survival_timer,
		"status": status_label.text if status_label else "",
		"ball_pos": [ball.position.x, ball.position.y],
		"ball_vel": [ball.velocity.x, ball.velocity.y],
		"ball_running": ball.running,
		"ball_visible": ball.visible,
		"paddle_bottom_x": $PaddleBottom.position.x,
		"paddle_top_x": $PaddleTop.position.x,
	}

func apply_snapshot(s: Dictionary) -> void:
	active = bool(s.get("active", false))
	survival_timer = float(s.get("survival_timer", survival_timer))
	if status_label:
		status_label.text = str(s.get("status", ""))
	var bp: Array = s.get("ball_pos", [ball.position.x, ball.position.y])
	ball.position = Vector2(float(bp[0]), float(bp[1]))
	var bv: Array = s.get("ball_vel", [ball.velocity.x, ball.velocity.y])
	ball.velocity = Vector2(float(bv[0]), float(bv[1]))
	ball.running = bool(s.get("ball_running", ball.running))
	ball.visible = bool(s.get("ball_visible", ball.visible))
	$PaddleBottom.position.x = float(s.get("paddle_bottom_x", $PaddleBottom.position.x))
	$PaddleTop.position.x = float(s.get("paddle_top_x", $PaddleTop.position.x))
