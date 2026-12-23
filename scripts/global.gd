extends Node

signal life_lost

var score: int = 0
var lives: int = 3

func reset_run() -> void:
	score = 0
	lives = 3
	
func lose_life(amount: int = 1) -> void:
	lives = max(0, lives - amount)
	life_lost.emit()
