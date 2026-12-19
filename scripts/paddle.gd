extends Node2D

@export var left_action:="p1_left"
@export var right_action:="p1_right"
@export var speed:=400.0
@export var size:=Vector2(100,50)
@export var arena_width:=900.0
@export var color:=Color.WHITE

func _process(delta: float) -> void:
	if Net.is_guest_online():
		return
	var dir:=Input.get_axis(left_action,right_action)
	if Net.is_host_role() and left_action == "p2_left":
		var remote_dir: float = Net.remote_axis()
		if remote_dir != 0.0:
			dir = remote_dir
	position.x=clamp(position.x+dir*speed*delta,size.x/2,arena_width-size.x/2)
	
func _draw() -> void:
	draw_rect(Rect2(-size / 2, size), color)
