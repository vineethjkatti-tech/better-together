extends Control

const WOBBLE_SHADER = preload("res://scripts/wobble_button.gdshader")

@onready var resume_button: Button = $CenterContainer/PanelContainer/MarginContainer/VBoxContainer/ResumeButton
@onready var restart_button: Button = $CenterContainer/PanelContainer/MarginContainer/VBoxContainer/RestartButton
@onready var main_menu_button: Button = $CenterContainer/PanelContainer/MarginContainer/VBoxContainer/MainMenuButton
@onready var mute_toggle: CheckButton = $SettingsPanel/CenterContainer/PanelContainer/MarginContainer/VBoxContainer/ToggleCont/MuteToggle
@onready var music_slider: HSlider = $SettingsPanel/CenterContainer/PanelContainer/MarginContainer/VBoxContainer/MusicCont/MusicSlider
@onready var sfx_slider: HSlider = $SettingsPanel/CenterContainer/PanelContainer/MarginContainer/VBoxContainer/SFXCont/SFXSlider
@onready var settings_panel: Control = $SettingsPanel
@onready var close_button: Button = $SettingsPanel/CenterContainer/PanelContainer/MarginContainer/VBoxContainer/CloseButton
@onready var settings_button: Button = $CenterContainer/PanelContainer/MarginContainer/VBoxContainer/SettingsButton

@onready var master_bus: int = AudioServer.get_bus_index("Master")
@onready var music_bus: int = AudioServer.get_bus_index("Music")
@onready var sfx_bus: int = AudioServer.get_bus_index("SFX")

func _ready() -> void:
	mute_toggle.button_pressed = AudioServer.is_bus_mute(master_bus)
	music_slider.value = db_to_linear(AudioServer.get_bus_volume_db(music_bus))
	sfx_slider.value = db_to_linear(AudioServer.get_bus_volume_db(sfx_bus))
	
	mute_toggle.toggled.connect(_on_mute_toggled)
	music_slider.value_changed.connect(_on_music_volume_changed)
	sfx_slider.value_changed.connect(_on_sfx_volume_changed)
	
	resume_button.pressed.connect(_on_resume_pressed)
	restart_button.pressed.connect(_on_restart_pressed)
	main_menu_button.pressed.connect(_on_main_menu_pressed)
	settings_button.pressed.connect(_on_settings_pressed)
	close_button.pressed.connect(_on_closed)
	
	_apply_wobbline(restart_button)
	_apply_wobbline(resume_button)
	_apply_wobbline(main_menu_button)
	_apply_wobbline(settings_button)
	_apply_wobbline(close_button)
	
func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		var player := get_tree().current_scene.get_node_or_null("Player")
		if player and player.get("is_dead"):
			return
		var should_pause := not get_tree().paused
		get_tree().paused = should_pause
		visible = should_pause
		get_viewport().set_input_as_handled()
	
func _on_resume_pressed() -> void:
	get_tree().paused = false
	visible = false

func _on_restart_pressed() -> void:
	get_tree().paused = false
	get_tree().reload_current_scene()

func _on_main_menu_pressed() -> void:
	get_tree().paused = false
	get_tree().change_scene_to_file("res://main_menu.tscn")
	
func _on_settings_pressed() -> void:
	settings_panel.visible = true
	
func _on_closed() -> void:
	settings_panel.visible = false
	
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
	tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw.tween_property(b, "scale", target, 0.1)\
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	
func _tween_wobble(m: ShaderMaterial, target: float) -> void:
	var current: Variant = m.get_shader_parameter("wobble_strength")
	var start_value: float = float(current) if current != null else 1.2
	var tw := create_tween()
	tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw.tween_method(func(v: float) -> void: m.set_shader_parameter("wobble_strength", v), start_value, target, 0.15)
	
func _on_mute_toggled(toggled_on: bool) -> void:
	AudioServer.set_bus_mute(master_bus, toggled_on)

func _on_music_volume_changed(value: float) -> void:
	AudioServer.set_bus_mute(music_bus, value <= 0.001)
	AudioServer.set_bus_volume_db(music_bus, linear_to_db(max(value, 0.001)))
	
func _on_sfx_volume_changed(value: float) -> void:
	AudioServer.set_bus_mute(sfx_bus, value <= 0.001)
	AudioServer.set_bus_volume_db(sfx_bus, linear_to_db(max(value, 0.001)))
	
