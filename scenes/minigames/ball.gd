extends Node2D
signal game_over(loser:int)
@export var area:=Vector2(560,360)
@export var radius:=10.0
@export var paddle_bottom:Node2D
@export var paddle_top:Node2D
@export var label:Label

var velocity:=Vector2.ZERO
var running:=true

func _ready() -> void:
	position=area/2
	var dir:= 1 if randf()>0.5 else -1
	velocity=Vector2(randf_range(-30,30),70*dir)

func _process(delta: float) -> void:
	if not running:
		return
	position+= velocity*delta
	if position.x< radius or position.x>area.x-radius:
		velocity.x*=-1
		position.x=clamp(position.x,radius,area.x-radius)
		
	_hit(paddle_bottom,-1)
	_hit(paddle_top,1)
	
	if position.y>area.y:
		_end(1)
	elif position.y<0:
		_end(2)

func _hit(p:Node2D,dir:int)->void:
	var half:Vector2=p.size/2
	if abs(position.x-p.position.x)<half.x+radius\
	and abs(position.y-p.position.y)<half.y+radius\
	and sign(velocity.y)!= dir:
		velocity.y=dir*abs(velocity.y)*1.02
		velocity.x+=(position.x-p.position.x)*1.0

func _end(loser:int)->void:
	running=false
	if label:
		label.text="player %d lost"%loser
	game_over.emit(loser)


func _draw() -> void:
	draw_circle(Vector2.ZERO,radius,Color.WHITE)
