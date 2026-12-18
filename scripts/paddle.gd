extends Node2D

@export var left_action:="p1_left"
@export var right_action:="p1_right"
@export var speed:=400.0
@export var size:=Vector2(100,50)
@export var arena_width:=900.0
@export var color:=Color.WHITE

func _process(delta: float) -> void:
	var dir:=Input.get_axis(left_action,right_action)
	position.x=clamp(position.x+dir*speed*delta,size.x/2,arena_width-size.x/2)
	
func _draw() -> void:
	draw_rect(Rect2(-size / 2, size), color)
