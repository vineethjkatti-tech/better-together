extends Area2D

signal activated

@export var press_brightness: Color = Color(1.35, 1.35, 1.35, 1.0)

@onready var visual: Sprite2D = $ColorRect
@onready var solid_body: StaticBody2D = $StaticBody2D

var mice_on_plate: int = 0
var is_triggered: bool = false
var base_visual_y: float = 0.0
var base_body_y: float = 0.0

func _ready() -> void:
	base_visual_y = visual.position.y
	base_body_y = solid_body.position.y
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)

	
func _on_body_entered(body: Node2D) -> void:
	if body is CharacterBody2D:
		mice_on_plate += 1
		print("mice on plate: ", mice_on_plate)
		var sink: float = 3.0 if mice_on_plate == 1 else 6.0
		visual.position.y = base_visual_y + sink
		solid_body.position.y = base_body_y + sink
		if mice_on_plate >= 2 and not is_triggered:
			is_triggered = true
			activated.emit()

func _on_body_exited(body: Node2D) -> void:
	if body is CharacterBody2D:
		mice_on_plate = max(0, mice_on_plate - 1)
		if not is_triggered:
			var sink: float = 3.0 if mice_on_plate == 1 else 6.0
			visual.position.y = base_visual_y + sink
			solid_body.position.y = base_body_y + sink

		
			
