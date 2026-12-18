class_name Ball
extends Node2D

signal game_over(loser: int)

@export var area: Vector2 = Vector2(560, 360)
@export var radius: float = 10.0
@export var paddle_bottom: Node2D
@export var paddle_top: Node2D
@export var label: Label

@onready var pong_sfx: AudioStreamPlayer = $"../Pong_SFX"

var velocity: Vector2 = Vector2.ZERO
var running: bool = true


func _ready() -> void:
	reset_ball()


func _process(delta: float) -> void:
	if Net.is_guest_online():
		return
	if not running:
		return
	# Move in small sub-steps and run ALL checks after each sub-step,
	# so the ball can never jump over a paddle between frames.
	var steps: int = maxi(1, int(velocity.length() * delta / 4.0))
	var step_delta: float = delta / steps
	for i in steps:
		position += velocity * step_delta
		if position.x < radius or position.x > area.x - radius:
			velocity.x *= -1
			pong_sfx.play()
			position.x = clamp(position.x, radius, area.x - radius)
		_hit(paddle_bottom, -1)
		_hit(paddle_top, 1)
		if position.y > area.y:
			_end(1)
			return
		elif position.y < 0:
			_end(2)
			return


func _hit(p: Node2D, dir: int) -> void:
	if p == null:
		return
	var half: Vector2 = p.size / 2
	if abs(position.x - p.position.x) < half.x + radius \
			and abs(position.y - p.position.y) < half.y + radius \
			and sign(velocity.y) != dir:
		velocity.y = dir * 90.0
		velocity.x = clampf(velocity.x + (position.x - p.position.x) * 2.0, -45.0, 45.0)
		pong_sfx.play()

func _end(loser: int) -> void:
	running = false
	if label:
		label.text = "player %d lost" % loser
	game_over.emit(loser)


func _draw() -> void:
	draw_circle(Vector2.ZERO, radius, Color.WHITE)


func reset_ball() -> void:
	position = area / 2
	var dir := 1 if randf() > 0.5 else -1
	velocity = Vector2(randf_range(-30, 30), 90 * dir)
	running = true
	visible = true
	if label:
		label.text = ""
	queue_redraw()
