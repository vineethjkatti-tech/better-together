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
@onready var correct_sfx: AudioStreamPlayer = $CorrectSFX
@onready var wrong_sfx: AudioStreamPlayer = $WrongSFX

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
	"q": "best co-op move on a hard gate",
	"a": "panic & jump off",
	"b": "sync up & hold",
	"correct": "b"	
},
{
	"q": "the more the merry??",
	"a": "christmas!!",
	"b": "the merrier!",
	"correct": "a"
},
{
	"q": "where does santa live??",
	"a": "finland?",
	"b": "hacklcubbbbbb",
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
	
func _action_pressed_raw(action: String) -> bool:
	if Net.is_host_role() and action.begins_with("p2_"):
		return Net.remote_pressed(action) or Input.is_action_pressed(action)
	return Input.is_action_pressed(action)

func _action_just_raw(action: String) -> bool:
	if Net.is_host_role() and action.begins_with("p2_"):
		return Net.remote_just(action) or Input.is_action_just_pressed(action)
	return Input.is_action_just_pressed(action)

func _arm_inputs() -> void:
	input_blocked.clear()
	for action: String in ["p1_left", "p1_right", "p2_left", "p2_right"]:
		input_blocked[action] = _action_pressed_raw(action)

func _answer_pressed(action: String) -> bool:
	if bool(input_blocked.get(action, false)):
		if not _action_pressed_raw(action):
			input_blocked[action] = false
		else:
			return false
	return _action_just_raw(action)

func _process(delta: float) -> void:
	if Net.is_guest_online():
		return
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
		if Net.debug:
			print("[NET-DEBUG] quiz choices p1='", p1_choice, "' p2='", p2_choice, "'")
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
		wrong_sfx.play()
	elif p1_choice == correct:
		Global.score += points_per_questions
		feedback_label.modulate = color_win
		feedback_label.text = "in sync! +%d pts" % points_per_questions
		correct_sfx.play()
	else:
		Global.lives = max(0, Global.lives - 1)
		feedback_label.modulate = color_lose
		feedback_label.text = "synced, but wrong! (-1 life)"
		wrong_sfx.play()
	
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

func get_snapshot() -> Dictionary:
	return {
		"current_index": current_index,
		"p1_choice": p1_choice,
		"p2_choice": p2_choice,
		"input_locked": input_locked,
		"round_finished": round_finished,
		"header": header_label.text,
		"question": question_label.text,
		"options": options_label.text,
		"feedback": feedback_label.text,
		"header_mod": header_label.modulate.to_html(),
		"question_mod": question_label.modulate.to_html(),
		"options_mod": options_label.modulate.to_html(),
		"feedback_mod": feedback_label.modulate.to_html(),
		"p1_badge_mod": p_1_badge.modulate.to_html(),
		"p2_badge_mod": p_2_badge.modulate.to_html(),
		"p1_status": p_1_status_label.text,
		"p2_status": p_2_status_label.text,
		"questions": questions.duplicate(true),
	}

func apply_snapshot(s: Dictionary) -> void:
	if s.has("questions"):
		questions.clear()
		for q: Dictionary in s["questions"]:
			questions.append(q)
	current_index = int(s.get("current_index", current_index))
	p1_choice = str(s.get("p1_choice", ""))
	p2_choice = str(s.get("p2_choice", ""))
	input_locked = bool(s.get("input_locked", input_locked))
	round_finished = bool(s.get("round_finished", round_finished))
	header_label.text = str(s.get("header", header_label.text))
	question_label.text = str(s.get("question", question_label.text))
	options_label.text = str(s.get("options", options_label.text))
	feedback_label.text = str(s.get("feedback", feedback_label.text))
	header_label.modulate = Color.html(str(s.get("header_mod", "ffffff")))
	question_label.modulate = Color.html(str(s.get("question_mod", "ffffff")))
	options_label.modulate = Color.html(str(s.get("options_mod", "ffffff")))
	feedback_label.modulate = Color.html(str(s.get("feedback_mod", "ffffff")))
	p_1_badge.modulate = Color.html(str(s.get("p1_badge_mod", "ffffff")))
	p_2_badge.modulate = Color.html(str(s.get("p2_badge_mod", "ffffff")))
	p_1_status_label.text = str(s.get("p1_status", p_1_status_label.text))
	p_2_status_label.text = str(s.get("p2_status", p_2_status_label.text))
	
	
	
	
	
