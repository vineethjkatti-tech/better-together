extends Node2D

@onready var game_slot: Control = $ScreenViewport/GameSlot
@onready var pressure_plate: Area2D = $PressurePlate

var minigame_queue: Array[PackedScene] = [
	preload("res://scenes/minigames/sync_quiz.tscn"),
	preload("res://scenes/minigames/doubles_pong.tscn"),
	preload("res://scenes/minigames/flappy_duo.tscn"),
]

var current_index: int = 0
var active_game: Node = null
var status_label: Label = null

func _ready() -> void:
	Global.reset_run()
	show_status("BOTH MICE ON CENTER PLATE\nTO POWER ON RADIO!")
	pressure_plate.activated.connect(_on_radio_powered_on)

func _on_radio_powered_on() -> void:
	clear_status()
	load_minigame(current_index)

func load_minigame(index: int) -> void:
	if active_game != null:
		active_game.hide()
		active_game.queue_free()
		active_game = null

	if index >= minigame_queue.size():
		show_status("YOU WIN! SCORE: " + str(Global.score))
		return

	active_game = minigame_queue[index].instantiate()
	game_slot.add_child(active_game)

	active_game.completed.connect(_on_minigame_completed)
	active_game.gameover.connect(_on_minigame_gameover)

func _on_minigame_completed() -> void:
	current_index += 1
	load_minigame(current_index)

func _on_minigame_gameover() -> void:
	if active_game != null:
		active_game.hide()
		active_game.queue_free()
		active_game = null
	show_status("RADIO POWERED DOWN!\nSCORE: " + str(Global.score))

func show_status(text: String) -> void:
	clear_status()
	status_label = Label.new()
	status_label.text = text
	status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	status_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	status_label.set_anchors_preset(Control.PRESET_FULL_RECT)
	game_slot.add_child(status_label)

func clear_status() -> void:
	if status_label != null:
		status_label.queue_free()
		status_label = null
