extends Node2D

const WOBBLE_SHADER: Shader = preload("res://scripts/wobble_button.gdshader")

@onready var game_slot: Control = $ScreenViewport/GameSlot
@onready var pressure_plate: Area2D = $PressurePlate
@onready var mouse1: CharacterBody2D = $mouse1
@onready var mouse2: CharacterBody2D = $mouse2
@onready var win_sfx: AudioStreamPlayer = $WinSFX
@onready var lose_sfx: AudioStreamPlayer = $LoseSFX
@onready var end_panel: Control = $ScreenViewport/EndPanel
@onready var end_label: Label = $ScreenViewport/EndPanel/EndLabel
@onready var play_again_button: Button = $ScreenViewport/EndPanel/ButtonRow/PlayAgainButton
@onready var quit_button: Button = $ScreenViewport/EndPanel/ButtonRow/QuitButton
@onready var pause_menu: Control = $ScreenViewport/PauseMenu
@onready var damage_flash: ColorRect = $ScreenViewport/DamageFlash
@onready var screen_viewport: Control = $ScreenViewport
@onready var transition_overlay: ColorRect = $ScreenViewport/TransitionOverlay

var _transitioning: bool = false
var minigame_queue: Array[PackedScene] = [
	preload("res://scenes/minigames/sync_quiz.tscn"),
	preload("res://scenes/minigames/doubles_pong.tscn"),
	preload("res://scenes/minigames/flappy_duo.tscn"),
]

var current_index: int = 0
var active_game: Node = null
var status_label: Label = null
var _snap_timer: float = 0.0
var _guest_snap_logged: bool = false
var _ready_timer: float = 0.0
var _host_started: bool = false
var _guest_started: bool = false
var base_screen_pos: Vector2
var shake_tween: Tween

func _ready() -> void:
	base_screen_pos = screen_viewport.position
	Global.life_lost.connect(_on_life_lost)
	
	Global.reset_run()
	show_status("BOTH MICE ON CENTER PLATE\nTO POWER ON RADIO!")
	pressure_plate.activated.connect(_on_radio_powered_on)
	end_panel.hide()
	play_again_button.pressed.connect(_on_play_again_pressed)
	quit_button.pressed.connect(_on_quit_pressed)
	
	_apply_wobbline(play_again_button)
	_apply_wobbline(quit_button)
	if Net.is_online():
		_setup_online()

func _setup_online() -> void:
	Net.paired.connect(_on_net_paired)
	Net.event_received.connect(_on_net_event)
	Net.peer_gone.connect(_on_net_peer_gone)
	Net.connection_failed.connect(_on_net_failed)
	if Net.is_host_role():
		show_status("ONLINE HOST - ROOM %s\nWAITING FOR PARTNER..." % Net.room_code)
	else:
		show_status("ONLINE GUEST - JOINING ROOM %s..." % Net.room_code)
	if Net.is_paired:
		_on_net_paired.call_deferred()

func _on_net_paired() -> void:
	if Net.debug:
		print("[NET-DEBUG] main paired handler as ", Net.mode)
	if Net.is_host_role():
		show_status("PARTNER CONNECTED\nWAITING FOR FRIEND TO READY UP...")
	else:
		Net.send_event("ready")
		show_status("CONNECTED - WAITING FOR HOST...")

func _on_net_event(event_name: String, data: Dictionary) -> void:
	if Net.debug:
		print("[NET-DEBUG] main event received: ", event_name, " as ", Net.mode)
	match event_name:
		"ready":
			if Net.is_host_role() and not _host_started:
				_host_started = true
				Net.send_event("start")
				clear_status()
				load_minigame(current_index)
		"start":
			if Net.is_guest_online():
				_guest_started = true
				clear_status()
				load_minigame(current_index)
		"end":
			_show_end_screen(str(data.get("msg", "")))
		"restart":
			if Net.is_guest_online():
				end_panel.hide()
				current_index = 0
				clear_status()
				load_minigame(0)
		"play_again":
			if Net.is_host_role():
				_on_play_again_pressed()

func _on_net_peer_gone() -> void:
	_host_started = false
	_guest_started = false
	if active_game != null:
		active_game.hide()
		active_game.queue_free()
		active_game = null
	end_panel.hide()
	show_status("PARTNER DISCONNECTED!\nTHEY LEFT THE MATCH")

func _on_net_failed() -> void:
	show_status("COULD NOT CONNECT TO SERVER\nIS THE RELAY RUNNING?")

func _process(delta: float) -> void:
	if Net.is_guest_online() and Net.is_paired and not _guest_started:
		_ready_timer -= delta
		if _ready_timer <= 0.0:
			_ready_timer = 1.0
			Net.send_event("ready")
	if Net.is_host_role() and Net.is_paired:
		_snap_timer -= delta
		if _snap_timer <= 0.0:
			_snap_timer = 1.0 / 60.0
			var snap_payload: Dictionary = {
				"index": current_index,
				"score": Global.score,
				"lives": Global.lives,
				"outer": _get_outer_state(),
			}
			if active_game != null and active_game.has_method("get_snapshot"):
				snap_payload["snap"] = active_game.get_snapshot()
			Net.send_snapshot(snap_payload)
	elif Net.is_guest_online() and not Net.latest_snapshot.is_empty():
		_apply_guest_snapshot(Net.latest_snapshot)

func _get_outer_state() -> Dictionary:
	# m2 is owned by the guest browser: do not overwrite it
	return {
		"m1": [mouse1.global_position.x, mouse1.global_position.y],
	}

func _apply_outer_state(o: Dictionary) -> void:
	if o.has("m1"):
		var m1: Array = o["m1"]
		mouse1.global_position = Vector2(float(m1[0]), float(m1[1]))
	if o.has("m2"):
		var m2: Array = o["m2"]
		mouse2.global_position = Vector2(float(m2[0]), float(m2[1]))

func _apply_guest_snapshot(s: Dictionary) -> void:
	Global.score = int(s.get("score", Global.score))
	Global.lives = int(s.get("lives", Global.lives))
	if s.has("outer"):
		_apply_outer_state(s["outer"])
	var idx: int = int(s.get("index", current_index))
	if idx != current_index:
		current_index = idx
		end_panel.hide()
		clear_status()
		load_minigame(idx)
	if active_game != null and active_game.has_method("apply_snapshot"):
		active_game.apply_snapshot(s.get("snap", {}))
	if Net.debug and not _guest_snap_logged:
		_guest_snap_logged = true
		print("[NET-DEBUG] guest applied first snapshot, game=", active_game.name if active_game else "none")

func _on_radio_powered_on() -> void:
	clear_status()
	_play_static_transition(func() -> void: load_minigame(current_index))

func load_minigame(index: int) -> void:
	if active_game != null:
		active_game.hide()
		active_game.queue_free()
		active_game = null
	
	if index >= minigame_queue.size():
		if win_sfx:
			win_sfx.play()
		var is_new_best := Global.check_and_save_high_score()
		var best_line := "NEW BEST: " + str(Global.high_score) if is_new_best else "BEST: " + str(Global.high_score)
		_show_end_screen("YOU WIN!\nSCORE: %d\n%s" % [Global.score, best_line])
		return

	active_game = minigame_queue[index].instantiate()
	game_slot.add_child(active_game)

	active_game.completed.connect(_on_minigame_completed)
	active_game.gameover.connect(_on_minigame_gameover)

func _on_minigame_completed() -> void:
	if end_panel.visible:
		return
	current_index += 1
	_play_static_transition(func() -> void: load_minigame(current_index))

func _on_minigame_gameover() -> void:
	if end_panel.visible:
		return
	if active_game != null:
		active_game.hide()
		active_game.queue_free()
		active_game = null
	if lose_sfx:
		lose_sfx.play()
	var _is_new_best := Global.check_and_save_high_score()
	var best_line := "NEW BEST: " + str(Global.high_score) if _is_new_best else "BEST: " + str(Global.high_score)
	_show_end_screen("RADIO POWERED DOWN!\nSCORE: " + str(Global.score))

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

func _show_end_screen(message: String) -> void:
	clear_status()
	end_label.text = message
	end_panel.show()
	if Net.is_host_role():
		Net.send_event("end", {"msg": message})

func _on_play_again_pressed() -> void:
	end_panel.hide()
	if Net.is_guest_online():
		Net.send_event("play_again")
		show_status("WAITING FOR HOST...")
		return
	current_index = 0
	Global.reset_run()
	if Net.is_host_role():
		Net.send_event("restart")
	# Option A: jump straight back into mini-game 1
	load_minigame(current_index)
	# Option B: require both mice on the center plate again
	# show_status("BOTH MICE ON CENTER PLATE\nTO POWER ON RADIO!")

func _on_quit_pressed() -> void:
	get_tree().quit()
	
func _apply_wobbline(b: BaseButton) -> void:
	var m := ShaderMaterial.new()
	m.shader = WOBBLE_SHADER
	b.material = m
	b.resized.connect(func() -> void: b.pivot_offset = b.size * 0.5)
	b.mouse_entered.connect(func() -> void:
		_tween_wobble(m, 5.0)
		_tween_squash(b, Vector2(1.08, 0.92))
	)
	b.mouse_exited.connect(func() -> void:
		_tween_wobble(m, 1.2)
		_tween_squash(b, Vector2.ONE)
	)
	b.button_down.connect(func() -> void: _tween_squash(b, Vector2(0.92, 1.10)))
	b.button_up.connect(func() -> void: _tween_squash(b, Vector2.ONE))

func _tween_squash(b: BaseButton, target: Vector2) -> void:
	var tw := create_tween()
	tw.tween_property(b, "scale", target, 0.1)\
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	
func _tween_wobble(m: ShaderMaterial, target: float) -> void:
	var current: Variant = m.get_shader_parameter("wobble_strength")
	var start_value: float = float(current) if current != null else 1.2
	var tw := create_tween()
	tw.tween_method(func(v: float) -> void: m.set_shader_parameter("wobble_strength", v), start_value, target, 0.15)
	
func _on_life_lost() -> void:
	# brief red flash
	damage_flash.color.a = 0.45
	var flash_tw := create_tween()
	flash_tw.tween_property(damage_flash, "color:a", 0.0, 0.25)
	
	# quick screen shake
	if shake_tween and shake_tween.is_valid():
		shake_tween.kill()
	shake_tween = create_tween()
	for i in range(4):
		var offset := Vector2(randf_range(-4.0, 4.0), randf_range(-3.0, 3.0))
		shake_tween.tween_property(screen_viewport, "position", base_screen_pos + offset, 0.03)
	shake_tween.tween_property(screen_viewport, "position", base_screen_pos, 0.04)
	
func _play_static_transition(on_midpoint: Callable) -> void:
	if _transitioning or transition_overlay == null:
		on_midpoint.call()
		return

	_transitioning = true
	var mat := transition_overlay.material as ShaderMaterial
	var tw := create_tween()

	# Fade static IN (0.0 -> 1.0) over 0.22 seconds
	tw.tween_method(
		func(v: float) -> void: mat.set_shader_parameter("intensity", v),
		0.0, 1.0, 0.22
	)
	# Swap the mini-games while the screen is completely covered in static
	tw.tween_callback(on_midpoint)
	# Fade static OUT (1.0 -> 0.0) over 0.28 seconds
	tw.tween_method(
		func(v: float) -> void: mat.set_shader_parameter("intensity", v),
		1.0, 0.0, 0.28
	)
	tw.tween_callback(func() -> void: _transitioning = false)
