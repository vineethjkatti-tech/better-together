extends Node

const SAVE_PATH := "user://save.cfg"

signal life_lost

var score: int = 0
var lives: int = 3
var high_score: int = 0

func reset_run() -> void:
	score = 0
	lives = 3
	
func lose_life(amount: int = 1) -> void:
	lives = max(0, lives - amount)
	life_lost.emit()

func check_and_save_high_score() -> bool:
	if score > high_score:
		high_score = score
		var cfg := ConfigFile.new()
		cfg.set_value("progress", "high_score", high_score)
		return true
	return false
	
func load_high_score() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) == OK:
		high_score = int(cfg.get_value("progress", "high_score", 0))
