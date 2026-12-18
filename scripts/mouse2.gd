extends CharacterBody2D

const SPEED = 300.0
const JUMP_VELOCITY = -400.0

# lets us use only one script to control two mice by changing the id for each mouse (eg: 1 and 2)
@export var player_id: int = 1
@export var gravity: float = 980.0
@export var jump_velocity: float = -340.0
@export var speed: float = 180.0

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D

func _physics_process(delta: float) -> void:
	# exact input action names for this mouse
	var prefix: String = "p" + str(player_id) + "_"
	var left_action: String = prefix + "move_left"
	var right_action: String = prefix + "move_right"
	var jump_action: String = prefix + "jump"
	
	# apply grav trap (niche reference)
	if not is_on_floor():
		velocity.y += gravity * delta
		
	# jump only if jump key presed and on floor
	if Input.is_action_pressed(jump_action) and is_on_floor() and not Net.is_online():
		velocity.y = jump_velocity
	
	# horizontal movement
	var direction: float = Input.get_axis(left_action, right_action)
	if Net.is_online():
		direction = 0.0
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
		sprite.flip_h = direction < 0
	
	
	
	
