extends Control

signal completed
signal gameover

@export var points_per_questions: int = 100
@export var reveal_duration: float = 1.4
@export var color_idle: Color = Color("#FFF1CF")
@export var color_p1: Color = Color("#E64B35")
@export var color_p2: Color = Color("#2F7Fe0")
@export var color_win: Color = Color("#ffc94d")
@export var color_lose: Color = Color("#8e4a5a")

@onready var header_label: Label = $HeaderLabel
@onready var question_label: Label = $QuestionLabel
@onready var options_label: Label = $OptionsLabel
@onready var p_1_badge: ColorRect = $P1Badge
@onready var p_1_status_label: Label = $P1Badge/P1StatusLabel
@onready var p_2_badge: ColorRect = $P2Badge
@onready var p_2_status_label: Label = $P2Badge/P2StatusLabel
@onready var feedback_label: Label = $FeedbackLabel

var questions: Array[Dictionary] = [
{
	"q": "what powers this giant radio",
	"a": "cheese",
	"b": "teamwork",
	"correct": "b"
},
{
	"q": "which mouse wins a solo run?",
	"a":"neither-duo only!",
	"b": "red scarf",
	"correct": "a"
},
{
	"q": "best co-op move ona hard gate",
	"a": "panic & jump off",
	"b": "sync up & hold",
	"correct": "b"
},
]

var current_index: int = 0
var p1_choice: String = "" # "", "a", or "b"
var p2_choice: String = "" # "", "a", or "b"
var input_locked: bool = false
var round_finished: bool = false
# Actions held at question load (key held from walking, or mouse standing on a pad)
# stay blocked until released, so carried-over input can't auto-answer.
var input_blocked: Dictionary = {}

func _ready() -> void:
	questions.shuffle() 
	_setup_labels()
	_load_question(0)
	
func _setup_labels() -> void:
	header_label.modulate = color_idle
	question_label.modulate = color_idle
	options_label.modulate = color_idle
	feedback_label.text = ""
	
func _load_question(index: int) -> void:
	if round_finished:
		return
		
	if index >= questions.size():
		round_finished = true
		input_locked = true
		feedback_label.modulate = color_win
		feedback_label.text = "quiz synced!"
		await get_tree().create_timer(0.8).timeout
		if not is_inside_tree():
			return
		completed.emit()
		return
		
	current_index = index
	p1_choice = ""
	p2_choice = ""
	input_locked = false
	_arm_inputs()
	
	var q: Dictionary = questions[current_index]
	header_label.text = "sync quiz %d/%d	|	score: %d	|	LIVES: %d" % [
		current_index + 1,
		questions.size(),
		Global.score,
		Global.lives
	]
	question_label.text = str(q.get("q", ""))
	options_label.text = "A (LEFT): %s\nB (RIGHT): %s" % [
		str(q.get("a", "")),
		str(q.get("b", ""))
	]
	feedback_label.text = "BOTH MICE MUST PICK"
	feedback_label.modulate = color_idle
	_refresh_player_ui()
	
func _arm_inputs() -> void:
	input_blocked.clear()
	for action: String in ["p1_left", "p1_right", "p2_left", "p2_right"]:
		input_blocked[action] = Input.is_action_pressed(action)

func _answer_pressed(action: String) -> bool:
	if bool(input_blocked.get(action, false)):
		if not Input.is_action_pressed(action):
			input_blocked[action] = false
		else:
			return false
	return Input.is_action_just_pressed(action)

func _process(delta: float) -> void:
	if input_locked or round_finished:
		return
		
	var changed: bool = false
	
	if _answer_pressed("p1_left"):
		p1_choice = "a"
		changed = true
	elif _answer_pressed("p1_right"):
		p1_choice = "b"
		changed = true
		
	if _answer_pressed("p2_left"):
		p2_choice = "a"
		changed = true
	elif _answer_pressed("p2_right"):
		p2_choice = "b"
		changed = true
		
	if changed:
		_refresh_player_ui()
		if p1_choice != "" and p2_choice != "":
			_resolve_round()
			
func _refresh_player_ui() -> void:
	p_1_status_label.text = "P1: %s" % ("WAIT..." if p1_choice == "" else p1_choice.to_upper())
	p_2_status_label.text = "P2: %s" % ("WAIT..." if p2_choice == "" else p2_choice.to_upper())

	if p_1_badge != null:
		p_1_badge.modulate = color_p1 if p1_choice != "" else color_p1.darkened(0.45)
	if p_2_badge != null:
		p_2_badge.modulate = color_p2 if p2_choice != "" else color_p2.darkened(0.45)
		
func _resolve_round() -> void:
	input_locked = true
	var correct: String = str(questions[current_index].get("correct", "a")).to_lower()
	
	if p1_choice != p2_choice:
		Global.lives = max(0, Global.lives - 1)
		feedback_label.modulate = color_lose
		feedback_label.text = "not in sync! (-1 life)"
	elif p1_choice == correct:
		Global.score += points_per_questions
		feedback_label.modulate = color_win
		feedback_label.text = "in sync! +%d pts" % points_per_questions
	else:
		Global.lives = max(0, Global.lives - 1)
		feedback_label.modulate = color_lose
		feedback_label.text = "synced, but wrong! (-1 life)"
	
	header_label.text = "sync quiz %d/%d	|	score: %d	|	LIVES: %d" % [
		current_index + 1,
		questions.size(),
		Global.score,
		Global.lives
	]	
	
	await get_tree().create_timer(reveal_duration).timeout
	if not is_inside_tree() or round_finished:
		return
		
	if Global.lives <= 0:
		round_finished = true
		gameover.emit()
		return
		
	_load_question(current_index + 1)
	
	
	
	
	
