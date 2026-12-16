extends Control

signal completed
signal gameover

func _process(_delta: float) -> void:
	if Input.is_action_just_pressed("p1_left"):
		Global.score += 100
		completed.emit()
