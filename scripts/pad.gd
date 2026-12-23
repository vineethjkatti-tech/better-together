extends Area2D

# change to 2 for second mouse so no need for another script
@export var action_name: String = "p1_left"
@export var pad_color: Color = Color("#E64B35") # Red for P1, Blue (#2F7FE0) for P2
@export var button_texture: Texture2D
@export var press_brightness: Color = Color(1.35, 1.35, 1.35, 1.0) 

@onready var visual: Sprite2D = $ButtonSprite
@onready var solid_body: StaticBody2D = $StaticBody2D
@onready var click_sfx: AudioStreamPlayer = $Click_SFX

var bodies_on_pad: int = 0
var base_visual_y: float = 0.0
var base_body_y: float = 0.0
var base_modualte: Color = Color.WHITE

func _ready() -> void:
	if button_texture:
		visual.texture = button_texture
	base_visual_y = visual.position.y
	base_body_y = solid_body.position.y
	base_modualte = visual.modulate
	
	# area2d's built in signals
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)
	
	# setting dynamic button texture for ease
	visual.texture = button_texture

func _pad_disabled() -> bool:
	# one control set per player: guest browser is P2, host browser is P1
	var is_p2_pad: bool = action_name.begins_with("p2_")
	if Net.is_guest_online() and not is_p2_pad:
		return true
	if Net.is_host_role() and is_p2_pad:
		return true
	return false

func _on_body_entered(body: Node2D) -> void:
	if _pad_disabled():
		return
	# only trigger if mouse steps
	if body is CharacterBody2D:
		bodies_on_pad += 1
		click_sfx.play()
		click_sfx.pitch_scale = randf_range(0.95, 1.05)
		if bodies_on_pad == 1:
			Input.action_press(action_name)
			visual.position.y = base_visual_y + 6.0 # Sink down visually
			solid_body.position.y = base_body_y + 6.0
			visual.modulate = press_brightness

func _on_body_exited(body: Node2D) -> void:
	if body is CharacterBody2D:
		bodies_on_pad = max(0, bodies_on_pad - 1)
		if bodies_on_pad == 0:
			Input.action_release(action_name)
			visual.position.y = base_visual_y
			solid_body.position.y = base_body_y
			# Smooth fade back to normal
			var tw := create_tween()
			tw.tween_property(visual, "modulate", base_modualte, 0.12)
