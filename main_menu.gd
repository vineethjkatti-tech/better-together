extends Control

const WOBBLE_SHADER: Shader = preload("res://scripts/wobble_button.gdshader")

@onready var play_button: Button = $CenterContainer/PanelContainer/MarginContainer/VBoxContainer/PlayButton
@onready var quit_button: Button = $CenterContainer/PanelContainer/MarginContainer/VBoxContainer/QuitButton

var _room_edit: LineEdit = null

func _ready() -> void:
	play_button.pressed.connect(_on_play_button_pressed)
	quit_button.pressed.connect(_on_quit_button_pressed)
	
	_apply_wobbline(play_button)
	_apply_wobbline(quit_button)
	_add_online_controls()

func _add_online_controls() -> void:
	var vbox: VBoxContainer = $CenterContainer/PanelContainer/MarginContainer/VBoxContainer
	
	var host_button := Button.new()
	host_button.text = "> Host Online"
	_style_menu_button(host_button)
	vbox.add_child(host_button)
	host_button.pressed.connect(_on_host_online_pressed)
	_apply_wobbline(host_button)
	
	var join_row := HBoxContainer.new()
	join_row.alignment = BoxContainer.ALIGNMENT_CENTER
	join_row.add_theme_constant_override("separation", 12)
	vbox.add_child(join_row)
	
	_room_edit = LineEdit.new()
	_room_edit.placeholder_text = "ROOM CODE"
	_room_edit.max_length = 6
	_room_edit.custom_minimum_size = Vector2(240, 0)
	_room_edit.add_theme_font_size_override("font_size", 36)
	join_row.add_child(_room_edit)
	
	var join_button := Button.new()
	join_button.text = "> Join Online"
	_style_menu_button(join_button)
	join_row.add_child(join_button)
	join_button.pressed.connect(_on_join_online_pressed)
	_apply_wobbline(join_button)

func _style_menu_button(b: Button) -> void:
	b.flat = true
	b.add_theme_color_override("font_color", play_button.get_theme_color("font_color"))
	b.add_theme_color_override("font_hover_color", play_button.get_theme_color("font_hover_color"))
	var font: Font = play_button.get_theme_font("font")
	if font:
		b.add_theme_font_override("font", font)
	b.add_theme_font_size_override("font_size", 44)

func _random_room_code() -> String:
	var alphabet := "ABCDEFGHJKLMNPQRSTUVWXYZ23456789"
	var code := ""
	for i: int in 4:
		code += alphabet[randi() % alphabet.length()]
	return code

func _on_host_online_pressed() -> void:
	Net.start_host(_random_room_code())
	get_tree().change_scene_to_file("res://main.tscn")

func _on_join_online_pressed() -> void:
	var code: String = _room_edit.text.strip_edges().to_upper()
	if code.length() < 3:
		_room_edit.placeholder_text = "ENTER 3+ CHARS"
		return
	Net.start_guest(code)
	get_tree().change_scene_to_file("res://main.tscn")
	
func _on_play_button_pressed() -> void:
	get_tree().change_scene_to_file("res://main.tscn")
	
func _on_quit_button_pressed() -> void:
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
