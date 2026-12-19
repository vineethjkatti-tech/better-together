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
	# guest browser is P2: it must not drive P1's mouse
	var jump_pressed: bool = false
	if not (Net.is_guest_online() and player_id == 1):
		jump_pressed = Input.is_action_pressed(jump_action)
	if Net.is_host_role() and player_id == 2:
		jump_pressed = Net.remote_pressed(jump_action)
	if jump_pressed and is_on_floor():
		velocity.y = jump_velocity
	
	# horizontal movement
	var direction: float = 0.0
	if not (Net.is_guest_online() and player_id == 1):
		direction = Input.get_axis(left_action, right_action)
	if Net.is_host_role() and player_id == 2:
		direction = Net.remote_axis()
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
	
	
	
	
