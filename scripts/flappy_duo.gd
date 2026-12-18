extends Control

signal completed
signal gameover

const ARENA_W: float = 370.0
const ARENA_H: float = 200.0
const GRAVITY: float = 260.0
const FLAP_VEL: float = -105.0
const BIRD_RADIUS: float = 7.0
const PIPE_WIDTH: float = 24.0
const PIPE_SPEED: float = 65.0
const GAP_HIEGHT:float = 78.0
const GOAL_GATES: int = 8

@onready var status_label: Label = $StatusLabel

# p1 and p2 start side by side in vertical lanes
var birds: Array[Dictionary] = [
	{"x": 85.0, "y": 85.0, "vy": 0.0, "action": "p1_action", "color": Color("#E64B35")},
	{"x": 85.0, "y": 115.0, "vy": 0.0, "action": "p2_action", "color": Color("#2F7FE0")}
]

var pipes: Array[Dictionary] = []
var spawn_timer: float = 0.0
var gates_cleared: int = 0
var running: bool = false

func _ready() -> void:
	_reset_round()
	
func _reset_round() -> void:
	birds[0]["y"] = 85.0
	birds[0]["vy"] = FLAP_VEL
	birds[1]["y"] = 115.0
	birds[1]["vy"] = FLAP_VEL
	pipes.clear()
	spawn_timer = 0.5
	gates_cleared = 0
	running = true
	status_label.text = "Gates: 0 / %d	|	Lives: %d" % [GOAL_GATES, Global.lives]
	queue_redraw()
	
func _process(delta: float) -> void:
	if not running:
		return
		
	# update both birds using virtual aciton pads
	for b in birds:
		if Input.is_action_just_pressed(b["action"]):
			b["vy"] = FLAP_VEL
		b["vy"] += GRAVITY * delta
		b["y"] += b["vy"] * delta 
			
		# floor/cieling hit check
		if b["y"] < BIRD_RADIUS or b["y"] > ARENA_H - BIRD_RADIUS:
			_on_crash()
			return
	
	# spawn new gates on a timer
	spawn_timer -= delta
	if spawn_timer <= 0.0:
		spawn_timer = 2.0
		var gap_y: float = randf_range(55.0, ARENA_H - 55.0)
		pipes.append({"x": ARENA_W + 10.0, "gap_y": gap_y, "scored": false})
		
	# move gates and check collisions / scoring
	for i in range(pipes.size() -1, -1, -1):
		var p: Dictionary = pipes[i]
		p["x"] -= PIPE_SPEED * delta
		
		#collision check for both the birds
		for b in birds:
			var in_x: bool = b["x"] + BIRD_RADIUS > p["x"] and b["x"] - BIRD_RADIUS < p["x"] + PIPE_WIDTH
			if in_x:
				var hit_top: bool = b["y"] - BIRD_RADIUS < p["gap_y"] - GAP_HIEGHT / 2.0
				var hit_bot: bool = b["y"] + BIRD_RADIUS > p["gap_y"] + GAP_HIEGHT / 2.0
				if hit_top or hit_bot:
						_on_crash()
						return

		# Score when a gate passes both birds
		if not p["scored"] and p["x"] + PIPE_WIDTH < birds[0]["x"]:
			p["scored"] = true
			gates_cleared += 1
			Global.score += 50
			status_label.text = "GATES: %d / %d   |   LIVES: %d" % [gates_cleared, GOAL_GATES, Global.lives]
			if gates_cleared >= GOAL_GATES:
				running = false
				status_label.text = "CLEAR! +%d PTS" % (GOAL_GATES * 50)
				await get_tree().create_timer(1.0).timeout
				completed.emit()
				return

		if p["x"] < -PIPE_WIDTH:
			pipes.remove_at(i)

	queue_redraw()

func _on_crash() -> void:
	running = false
	Global.lives -= 1
	status_label.text = "CRASH! LIVES: %d" % Global.lives
	await get_tree().create_timer(1.2).timeout
	if Global.lives <= 0:
		gameover.emit()
	else:
		_reset_round()

func _draw() -> void:
	# Draw pipes
	var pipe_color := Color("#79CDBB")
	for p in pipes:
		var top_h: float = p["gap_y"] - GAP_HIEGHT / 2.0
		var bot_y: float = p["gap_y"] + GAP_HIEGHT / 2.0
		draw_rect(Rect2(p["x"], 0, PIPE_WIDTH, top_h), pipe_color)
		draw_rect(Rect2(p["x"], bot_y, PIPE_WIDTH, ARENA_H - bot_y), pipe_color)

	# Draw both birds
	for b in birds:
		draw_circle(Vector2(b["x"], b["y"]), BIRD_RADIUS, b["color"])
	
	
	
	
	
	
