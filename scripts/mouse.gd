extends CharacterBody2D

const SPEED = 300.0
const JUMP_VELOCITY = -400.0

# lets us use only one script to control two mice by changing the id for each mouse (eg: 1 and 2)
@export var player_id: int = 1
@export var gravity: float = 980.0
@export var jump_velocity: float = -340.0
@export var speed: float = 180.0

# dash
@export var dash_speed: float = 440.0
@export var dash_duration: float = 0.14
@export var dash_cooldown: float = 0.65

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D

var cooldown_timer: float = 0.0
var dash_timer: float = 0.0
var dash_dir: float = 0.0
var facing_dir: float =  1.0 # remembers last direction faces

func _physics_process(delta: float) -> void:
	# exact input action names for this mouse
	var prefix: String = "p" + str(player_id) + "_"
	var left_action: String = prefix + "move_left"
	var right_action: String = prefix + "move_right"
	var jump_action: String = prefix + "jump"
	var dash_action: String = prefix + "dash"
	
	# update timers
	if cooldown_timer > 0.0:
		cooldown_timer -= delta
	if dash_timer > 0.0:
		dash_timer -= delta
		
	# horizontal input
	var direction: float = Input.get_axis(left_action, right_action)
	if direction != 0.0:
		facing_dir = sign(direction)
		
	if Input.is_action_just_pressed(dash_action) and cooldown_timer <= 0.0:
		dash_dir = facing_dir
		dash_timer = dash_duration
		cooldown_timer = dash_cooldown
		velocity.y = 0.0 # keeps dashing locked to horizontal
		_play_dash_flash()
		
		# movement dash and normal movement
	if dash_timer > 0.0:
		velocity.x = dash_dir * dash_speed
	else:
			# apply grav trap (niche reference)
			if not is_on_floor():
				velocity.y += gravity * delta
	
			if Input.is_action_just_pressed(jump_action) and is_on_floor():
				velocity.y = jump_velocity
				
			if direction != 0.0:
				velocity.x = direction * speed
			else:
				velocity.x = move_toward(velocity.x, 0.0, speed)
	move_and_slide()
	
	if not is_on_floor():
		if sprite.animation != "jump":
			sprite.play("jump")
	elif abs(velocity.x) > 10.0:
		if sprite.animation != "run":
			sprite.play("run")
	else:
		if sprite.animation != "idle":
			sprite.play("idle")

	if direction != 0.0:
		sprite.flip_h = direction > 0
		
func _play_dash_flash() -> void:
	var tw := create_tween()
	modulate = Color(1.5, 1.5,1.5, 1.0)
	tw.tween_property(self, "modulate", Color.WHITE, dash_duration)
	
	
	
	
