extends Node3D

const WeldingModel = preload("res://scripts/welding_model.gd")
const FLOOR_SIZE := Vector3(18.0, 0.2, 18.0)
const MOVE_SPEED := 3.15
const GRAVITY := 19.0
const JOYSTICK_RADIUS := 82.0
const LOOK_SENSITIVITY := 0.0042
const WELD_DURATION := 3.4

var player: CharacterBody3D
var camera: Camera3D
var move_touch_id := -1
var look_touch_id := -1
var move_origin := Vector2.ZERO
var move_vector := Vector2.ZERO
var pitch := deg_to_rad(-13.0)
var yaw := 0.0

var status_label: Label
var training_panel: PanelContainer
var result_label: Label
var current_slider: HSlider
var speed_slider: HSlider
var angle_slider: HSlider
var arc_slider: HSlider
var current_value_label: Label
var speed_value_label: Label
var angle_value_label: Label
var arc_value_label: Label
var arc_button: Button

var welding_active := false
var weld_elapsed := 0.0
var spark_timer := 0.0
var arc_light: OmniLight3D
var arc_visual: MeshInstance3D
var spark_material: StandardMaterial3D
var active_sparks: Array[Dictionary] = []
var last_bead: MeshInstance3D
var rng := RandomNumberGenerator.new()

func _ready() -> void:
	rng.randomize()
	_build_environment()
	_build_workshop()
	_build_player()
	_build_arc_effect()
	_build_hud()

func _process(delta: float) -> void:
	_update_welding(delta)
	_update_sparks(delta)

func _physics_process(delta: float) -> void:
	_update_player(delta)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed:
			var screen_width := get_viewport().get_visible_rect().size.x
			if event.position.x < screen_width * 0.48 and move_touch_id == -1:
				move_touch_id = event.index
				move_origin = event.position
				move_vector = Vector2.ZERO
			elif event.position.x >= screen_width * 0.48 and look_touch_id == -1:
				look_touch_id = event.index
		else:
			if event.index == move_touch_id:
				move_touch_id = -1
				move_vector = Vector2.ZERO
			if event.index == look_touch_id:
				look_touch_id = -1
	elif event is InputEventScreenDrag:
		if event.index == move_touch_id:
			move_vector = ((event.position - move_origin) / JOYSTICK_RADIUS).limit_length(1.0)
		elif event.index == look_touch_id:
			_apply_look(event.screen_relative)
	elif event is InputEventMouseMotion and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		_apply_look(event.relative)

func _apply_look(relative: Vector2) -> void:
	yaw -= relative.x * LOOK_SENSITIVITY
	pitch = clampf(pitch - relative.y * LOOK_SENSITIVITY, deg_to_rad(-72.0), deg_to_rad(52.0))
	player.rotation.y = yaw
	camera.rotation.x = pitch

func _update_player(delta: float) -> void:
	var input_vector := move_vector
	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
		input_vector.y -= 1.0
	if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
		input_vector.y += 1.0
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
		input_vector.x -= 1.0
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
		input_vector.x += 1.0

	input_vector = input_vector.limit_length(1.0)
	var direction := player.global_transform.basis * Vector3(input_vector.x, 0.0, input_vector.y)
	direction.y = 0.0
	direction = direction.normalized()
	player.velocity.x = direction.x * MOVE_SPEED
	player.velocity.z = direction.z * MOVE_SPEED
	if not player.is_on_floor():
		player.velocity.y -= GRAVITY * delta
	else:
		player.velocity.y = -0.15
	player.move_and_slide()

func _build_environment() -> void:
	var world := WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color(0.055, 0.067, 0.082)
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.48, 0.55, 0.66)
	environment.ambient_light_energy = 0.72
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	environment.glow_enabled = true
	environment.glow_intensity = 0.38
	environment.glow_strength = 0.55
	environment.fog_enabled = true
	environment.fog_light_color = Color(0.20, 0.23, 0.27)
	environment.fog_density = 0.006
	world.environment = environment
	add_child(world)

	var key_light := DirectionalLight3D.new()
	key_light.rotation_degrees = Vector3(-48.0, -28.0, 0.0)
	key_light.light_color = Color(0.82, 0.88, 1.0)
	key_light.light_energy = 1.05
	key_light.shadow_enabled = true
	add_child(key_light)

	_add_omni_light(Vector3(-3.4, 3.6, -1.0), Color(0.70, 0.82, 1.0), 1.15, 8.0)
	_add_omni_light(Vector3(3.8, 3.4, -2.0), Color(1.0, 0.77, 0.53), 1.0, 7.0)
	_add_omni_light(Vector3(0.0, 3.7, 4.0), Color(0.72, 0.82, 1.0), 0.75, 6.0)

func _build_workshop() -> void:
	var concrete := _procedural_material(Color(0.105, 0.12, 0.14), 0.08, 0.92, 0.035, 5.0, 731)
	var wall_mat := _procedural_material(Color(0.16, 0.19, 0.22), 0.18, 0.82, 0.050, 4.0, 128)
	var steel := _procedural_material(Color(0.22, 0.26, 0.29), 0.78, 0.34, 0.085, 2.4, 409)
	var dark_steel := _material(Color(0.055, 0.067, 0.078), 0.58, 0.48)
	var blue_paint := _material(Color(0.055, 0.20, 0.29), 0.42, 0.38)
	var safety_yellow := _material(Color(0.95, 0.57, 0.045), 0.12, 0.5)
	var curtain_mat := _material(Color(0.055, 0.24, 0.22), 0.0, 0.95)
	var light_mat := _material(Color(0.88, 0.94, 1.0), 0.0, 0.3)
	light_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	light_mat.emission_enabled = true
	light_mat.emission = Color(0.72, 0.84, 1.0)
	light_mat.emission_energy_multiplier = 1.6

	_add_box("Concrete floor", FLOOR_SIZE, Vector3(0.0, -0.1, 0.0), concrete, true)
	_add_box("Rear wall", Vector3(18.0, 5.2, 0.25), Vector3(0.0, 2.5, -7.1), wall_mat, true)
	_add_box("Left wall", Vector3(0.25, 5.2, 14.2), Vector3(-9.0, 2.5, 0.0), wall_mat, true)
	_add_box("Right wall", Vector3(0.25, 5.2, 14.2), Vector3(9.0, 2.5, 0.0), wall_mat, true)
	_add_box("Front wall", Vector3(18.0, 5.2, 0.25), Vector3(0.0, 2.5, 7.1), wall_mat, true)
	_add_visual_box("Ceiling beam", Vector3(18.0, 0.22, 0.28), Vector3(0.0, 4.9, -6.7), dark_steel)

	# Floor safety lanes and concrete expansion joints.
	_add_visual_box("Safety line left", Vector3(0.055, 0.012, 7.0), Vector3(-4.7, 0.008, 0.0), safety_yellow)
	_add_visual_box("Safety line right", Vector3(0.055, 0.012, 7.0), Vector3(4.7, 0.008, 0.0), safety_yellow)
	for i in range(1, 7):
		_add_visual_box("Floor joint", Vector3(17.5, 0.008, 0.018), Vector3(0.0, 0.006, -6.0 + float(i) * 1.8), dark_steel)

	# Main heavy fabrication bench.
	_add_box("Workbench top", Vector3(3.35, 0.18, 1.95), Vector3(0.0, 0.94, 0.0), dark_steel, true)
	for x in [-1.43, 1.43]:
		for z in [-0.78, 0.78]:
			_add_box("Workbench leg", Vector3(0.16, 0.9, 0.16), Vector3(x, 0.45, z), steel, true)
	for z in [-0.65, 0.65]:
		_add_box("Workbench lower brace", Vector3(2.9, 0.09, 0.10), Vector3(0.0, 0.34, z), steel, true)
	_add_visual_box("Bench front lip", Vector3(3.35, 0.09, 0.055), Vector3(0.0, 0.98, 0.99), steel)

	# Steel coupon and simple holding fixtures.
	_add_box("Practice steel plate", Vector3(1.55, 0.06, 0.66), Vector3(0.0, 1.06, -0.04), _material(Color(0.39, 0.43, 0.46), 0.86, 0.29), true)
	_add_visual_box("Left plate clamp", Vector3(0.16, 0.16, 0.13), Vector3(-0.83, 1.16, -0.04), safety_yellow)
	_add_visual_box("Right plate clamp", Vector3(0.16, 0.16, 0.13), Vector3(0.83, 1.16, -0.04), safety_yellow)
	_add_visual_box("Back plate stop", Vector3(1.72, 0.08, 0.08), Vector3(0.0, 1.13, -0.42), steel)

	# Power source, control panel, knobs and cooling vents.
	_add_box("Welding machine body", Vector3(0.78, 1.05, 0.68), Vector3(-2.45, 0.68, -1.18), blue_paint, true)
	_add_visual_box("Machine front panel", Vector3(0.63, 0.74, 0.055), Vector3(-2.45, 0.70, -0.825), dark_steel)
	_add_visual_box("Machine display", Vector3(0.37, 0.17, 0.025), Vector3(-2.45, 0.94, -0.79), _emission_material(Color(0.12, 0.85, 0.75), 1.8))
	_add_cylinder_visual("Current knob", 0.065, 0.035, Vector3(-2.62, 0.64, -0.78), Vector3(90.0, 0.0, 0.0), steel)
	_add_cylinder_visual("Voltage knob", 0.065, 0.035, Vector3(-2.28, 0.64, -0.78), Vector3(90.0, 0.0, 0.0), steel)
	for i in range(5):
		_add_visual_box("Machine vent", Vector3(0.42, 0.018, 0.018), Vector3(-2.45, 0.30 + float(i) * 0.065, -0.79), dark_steel)

	# Gas cylinder and industrial accessories.
	_add_cylinder_visual("Shielding gas cylinder", 0.22, 1.25, Vector3(-3.65, 0.64, -1.4), Vector3.ZERO, blue_paint)
	_add_cylinder_visual("Cylinder neck", 0.075, 0.16, Vector3(-3.65, 1.34, -1.4), Vector3.ZERO, steel)
	_add_cylinder_visual("Cylinder valve", 0.035, 0.20, Vector3(-3.65, 1.48, -1.4), Vector3(0.0, 0.0, 90.0), safety_yellow)
	_add_visual_box("Tool cabinet", Vector3(1.25, 1.55, 0.62), Vector3(6.8, 0.78, -5.9), blue_paint)
	for i in range(4):
		_add_visual_box("Cabinet drawer", Vector3(1.12, 0.035, 0.035), Vector3(6.8, 0.35 + float(i) * 0.32, -5.56), steel)

	# Welding screen and frame.
	for x in [3.15, 5.4]:
		_add_box("Curtain post", Vector3(0.07, 2.7, 0.07), Vector3(x, 1.35, -2.2), steel, true)
	_add_visual_box("Curtain crossbar", Vector3(2.32, 0.07, 0.07), Vector3(4.275, 2.68, -2.2), steel)
	_add_visual_box("Welding curtain", Vector3(2.12, 2.25, 0.045), Vector3(4.275, 1.48, -2.2), curtain_mat)

	# Ceiling fixtures: emissive panels plus low-cost local lights.
	for x in [-5.4, 0.0, 5.4]:
		_add_visual_box("LED workshop panel", Vector3(1.5, 0.06, 0.52), Vector3(x, 4.72, -3.4), light_mat)

func _build_player() -> void:
	player = CharacterBody3D.new()
	player.name = "Player"
	player.position = Vector3(0.0, 0.02, 3.55)
	player.floor_snap_length = 0.22
	player.floor_max_angle = deg_to_rad(48.0)
	add_child(player)

	var collision := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.31
	capsule.height = 1.82
	collision.shape = capsule
	collision.position.y = 0.91
	player.add_child(collision)

	camera = Camera3D.new()
	camera.name = "PlayerCamera"
	camera.position = Vector3(0.0, 1.61, 0.0)
	camera.rotation.x = pitch
	camera.current = true
	camera.fov = 74.0
	player.add_child(camera)

func _build_arc_effect() -> void:
	arc_light = OmniLight3D.new()
	arc_light.light_color = Color(0.42, 0.72, 1.0)
	arc_light.light_energy = 3.2
	arc_light.omni_range = 2.2
	arc_light.shadow_enabled = false
	arc_light.visible = false
	add_child(arc_light)

	arc_visual = MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 0.065
	sphere.height = 0.13
	sphere.radial_segments = 10
	sphere.rings = 6
	arc_visual.mesh = sphere
	arc_visual.material_override = _emission_material(Color(0.72, 0.88, 1.0), 5.0)
	arc_visual.visible = false
	add_child(arc_visual)

	spark_material = _emission_material(Color(1.0, 0.48, 0.08), 3.0)

func _build_hud() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(root)

	var top_panel := PanelContainer.new()
	top_panel.position = Vector2(18.0, 18.0)
	top_panel.custom_minimum_size = Vector2(360.0, 82.0)
	top_panel.add_theme_stylebox_override("panel", _panel_style(Color(0.025, 0.035, 0.045, 0.88)))
	root.add_child(top_panel)
	var top_column := VBoxContainer.new()
	top_panel.add_child(top_column)
	var heading := Label.new()
	heading.text = "WELDING SIMULATOR"
	heading.add_theme_font_size_override("font_size", 21)
	heading.add_theme_color_override("font_color", Color(0.9, 0.94, 0.98))
	top_column.add_child(heading)
	status_label = Label.new()
	status_label.text = "OFICINA • TREINAMENTO SMAW"
	status_label.add_theme_font_size_override("font_size", 13)
	status_label.add_theme_color_override("font_color", Color(0.59, 0.76, 0.83))
	top_column.add_child(status_label)

	var crosshair := Label.new()
	crosshair.text = "＋"
	crosshair.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	crosshair.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	crosshair.add_theme_font_size_override("font_size", 23)
	crosshair.add_theme_color_override("font_color", Color(0.9, 0.96, 1.0, 0.75))
	crosshair.set_anchors_preset(Control.PRESET_CENTER)
	crosshair.position = Vector2(-14.0, -18.0)
	crosshair.size = Vector2(28.0, 36.0)
	root.add_child(crosshair)

	var move_hint := Label.new()
	move_hint.text = "◉\nMOVER"
	move_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	move_hint.add_theme_font_size_override("font_size", 18)
	move_hint.add_theme_color_override("font_color", Color(0.9, 0.95, 1.0, 0.55))
	move_hint.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	move_hint.position = Vector2(24.0, -112.0)
	move_hint.size = Vector2(112.0, 88.0)
	root.add_child(move_hint)

	var look_hint := Label.new()
	look_hint.text = "ARRASTE\nOLHAR"
	look_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	look_hint.add_theme_font_size_override("font_size", 15)
	look_hint.add_theme_color_override("font_color", Color(0.9, 0.95, 1.0, 0.48))
	look_hint.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	look_hint.position = Vector2(-150.0, -112.0)
	look_hint.size = Vector2(100.0, 82.0)
	root.add_child(look_hint)

	var train_button := Button.new()
	train_button.text = "BANCADA  ›"
	train_button.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	train_button.position = Vector2(-190.0, -76.0)
	train_button.size = Vector2(166.0, 58.0)
	train_button.add_theme_font_size_override("font_size", 18)
	train_button.add_theme_stylebox_override("normal", _button_style(Color(0.08, 0.30, 0.38, 0.96)))
	train_button.add_theme_stylebox_override("hover", _button_style(Color(0.10, 0.40, 0.48, 1.0)))
	train_button.add_theme_stylebox_override("pressed", _button_style(Color(0.04, 0.20, 0.26, 1.0)))
	train_button.pressed.connect(_open_training)
	root.add_child(train_button)

	_build_training_panel(root)

func _build_training_panel(root: Control) -> void:
	training_panel = PanelContainer.new()
	training_panel.set_anchors_preset(Control.PRESET_CENTER)
	training_panel.position = Vector2(-250.0, -205.0)
	training_panel.size = Vector2(500.0, 410.0)
	training_panel.add_theme_stylebox_override("panel", _panel_style(Color(0.035, 0.048, 0.058, 0.97)))
	training_panel.visible = false
	root.add_child(training_panel)

	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 9)
	training_panel.add_child(column)

	var title := Label.new()
	title.text = "TREINAMENTO • ELETRODO REVESTIDO"
	title.add_theme_font_size_override("font_size", 19)
	title.add_theme_color_override("font_color", Color(0.92, 0.95, 0.98))
	column.add_child(title)

	var description := Label.new()
	description.text = "SMAW / E6013 / 2,5 mm  •  Ajuste os parâmetros e execute o cordão."
	description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	description.add_theme_font_size_override("font_size", 12)
	description.add_theme_color_override("font_color", Color(0.62, 0.73, 0.78))
	column.add_child(description)

	current_slider = _add_parameter_slider(column, "Corrente", 50.0, 110.0, 1.0, 80.0, "A")
	speed_slider = _add_parameter_slider(column, "Velocidade de avanço", 1.0, 8.0, 0.1, 4.0, "mm/s")
	angle_slider = _add_parameter_slider(column, "Ângulo de trabalho", 45.0, 90.0, 1.0, 70.0, "°")
	arc_slider = _add_parameter_slider(column, "Comprimento do arco", 1.0, 6.0, 0.1, 3.0, "mm")

	result_label = Label.new()
	result_label.text = "Objetivo: obter um cordão uniforme e controlar o aporte térmico."
	result_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	result_label.custom_minimum_size.y = 42.0
	result_label.add_theme_font_size_override("font_size", 12)
	result_label.add_theme_color_override("font_color", Color(0.76, 0.84, 0.87))
	column.add_child(result_label)

	var buttons := HBoxContainer.new()
	column.add_child(buttons)
	arc_button = Button.new()
	arc_button.text = "INICIAR CORDÃO"
	arc_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	arc_button.custom_minimum_size.y = 48.0
	arc_button.add_theme_font_size_override("font_size", 16)
	arc_button.add_theme_stylebox_override("normal", _button_style(Color(0.72, 0.25, 0.06, 1.0)))
	arc_button.add_theme_stylebox_override("hover", _button_style(Color(0.90, 0.34, 0.08, 1.0)))
	arc_button.add_theme_stylebox_override("pressed", _button_style(Color(0.50, 0.16, 0.03, 1.0)))
	arc_button.pressed.connect(_start_weld)
	buttons.add_child(arc_button)

	var close_button := Button.new()
	close_button.text = "FECHAR"
	close_button.custom_minimum_size = Vector2(100.0, 48.0)
	close_button.pressed.connect(_close_training)
	buttons.add_child(close_button)

func _add_parameter_slider(parent: VBoxContainer, title: String, minimum: float, maximum: float, step: float, initial: float, unit: String) -> HSlider:
	var row := VBoxContainer.new()
	row.add_theme_constant_override("separation", 1)
	parent.add_child(row)
	var top := HBoxContainer.new()
	row.add_child(top)
	var name_label := Label.new()
	name_label.text = title
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_label.add_theme_font_size_override("font_size", 13)
	top.add_child(name_label)
	var value_label := Label.new()
	value_label.text = "%s %s" % [str(initial), unit]
	value_label.custom_minimum_size.x = 80.0
	value_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	value_label.add_theme_font_size_override("font_size", 13)
	value_label.add_theme_color_override("font_color", Color(0.45, 0.85, 0.92))
	top.add_child(value_label)
	var slider := HSlider.new()
	slider.min_value = minimum
	slider.max_value = maximum
	slider.step = step
	slider.value = initial
	slider.custom_minimum_size.y = 20.0
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.value_changed.connect(_update_parameter_value.bind(value_label, unit))
	row.add_child(slider)
	return slider

func _update_parameter_value(value: float, label: Label, unit: String) -> void:
	label.text = "%.1f %s" % [value, unit]

func _open_training() -> void:
	if player.global_position.distance_to(Vector3(0.0, 0.0, 0.0)) > 5.2:
		status_label.text = "APROXIME-SE DA BANCADA PARA TREINAR"
		return
	training_panel.visible = true
	status_label.text = "ESTAÇÃO SMAW • E6013"

func _close_training() -> void:
	training_panel.visible = false

func _start_weld() -> void:
	if welding_active:
		return
	welding_active = true
	weld_elapsed = 0.0
	spark_timer = 0.0
	training_panel.visible = false
	arc_button.disabled = true
	arc_button.text = "ARCO ATIVO..."
	arc_light.visible = true
	arc_visual.visible = true
	status_label.text = "ARCO ATIVO • MANTENHA A ATENÇÃO"

func _update_welding(delta: float) -> void:
	if not welding_active:
		return
	weld_elapsed += delta
	var progress := clampf(weld_elapsed / WELD_DURATION, 0.0, 1.0)
	var arc_position := Vector3(lerpf(-0.62, 0.62, progress), 1.16, -0.04)
	arc_light.position = arc_position
	arc_visual.position = arc_position
	spark_timer -= delta
	if spark_timer <= 0.0:
		_spawn_sparks(arc_position)
		spark_timer = 0.09
	if progress >= 1.0:
		_finish_weld()

func _finish_weld() -> void:
	welding_active = false
	arc_light.visible = false
	arc_visual.visible = false
	_create_weld_bead()
	arc_button.disabled = false
	arc_button.text = "EXECUTAR NOVAMENTE"

	var evaluation: Dictionary = WeldingModel.evaluate_smaw(
		current_slider.value,
		speed_slider.value,
		angle_slider.value,
		arc_slider.value
	)
	var score: int = evaluation["score"]
	result_label.text = "RESULTADO: %s • %d/100\n%s" % [evaluation["grade"], score, evaluation["issue"]]
	if score >= 78:
		status_label.text = "CORDÃO CONCLUÍDO • BOM TRABALHO"
	else:
		status_label.text = "CORDÃO CONCLUÍDO • AJUSTE OS PARÂMETROS"
	training_panel.visible = true

func _create_weld_bead() -> void:
	if is_instance_valid(last_bead):
		last_bead.queue_free()
	last_bead = MeshInstance3D.new()
	last_bead.name = "PracticeWeldBead"
	var bead_mesh := CylinderMesh.new()
	bead_mesh.top_radius = 0.020
	bead_mesh.bottom_radius = 0.026
	bead_mesh.height = 1.18
	bead_mesh.radial_segments = 12
	last_bead.mesh = bead_mesh
	last_bead.material_override = _material(Color(0.27, 0.31, 0.34), 0.84, 0.28)
	last_bead.position = Vector3(0.0, 1.105, -0.04)
	last_bead.rotation.z = deg_to_rad(90.0)
	add_child(last_bead)

func _spawn_sparks(origin: Vector3) -> void:
	for i in range(3):
		var spark := MeshInstance3D.new()
		var mesh := SphereMesh.new()
		mesh.radius = rng.randf_range(0.009, 0.018)
		mesh.height = mesh.radius * 2.0
		mesh.radial_segments = 6
		mesh.rings = 3
		spark.mesh = mesh
		spark.material_override = spark_material
		spark.position = origin + Vector3(rng.randf_range(-0.035, 0.035), 0.0, rng.randf_range(-0.035, 0.035))
		add_child(spark)
		active_sparks.append({
			"node": spark,
			"velocity": Vector3(rng.randf_range(-1.8, 1.8), rng.randf_range(0.7, 2.8), rng.randf_range(-1.3, 1.3)),
			"life": rng.randf_range(0.22, 0.46)
		})

func _update_sparks(delta: float) -> void:
	for i in range(active_sparks.size() - 1, -1, -1):
		var data: Dictionary = active_sparks[i]
		var spark: MeshInstance3D = data["node"]
		var velocity: Vector3 = data["velocity"]
		var life: float = float(data["life"]) - delta
		if life <= 0.0 or not is_instance_valid(spark):
			if is_instance_valid(spark):
				spark.queue_free()
			active_sparks.remove_at(i)
			continue
		spark.position += velocity * delta
		velocity.y -= 6.0 * delta
		data["velocity"] = velocity
		data["life"] = life
		active_sparks[i] = data

func _add_box(node_name: String, size: Vector3, location: Vector3, material: Material, collidable: bool) -> void:
	var body: Node3D
	if collidable:
		body = StaticBody3D.new()
	else:
		body = Node3D.new()
	body.name = node_name.replace(" ", "")
	body.position = location
	var mesh_instance := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh_instance.mesh = mesh
	mesh_instance.material_override = material
	body.add_child(mesh_instance)
	if collidable:
		var collision := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = size
		collision.shape = shape
		body.add_child(collision)
	add_child(body)

func _add_visual_box(node_name: String, size: Vector3, location: Vector3, material: Material) -> void:
	_add_box(node_name, size, location, material, false)

func _add_cylinder_visual(node_name: String, radius: float, height: float, location: Vector3, rotation_degrees: Vector3, material: Material, collidable: bool = false) -> void:
	var instance: Node3D
	if collidable:
		instance = StaticBody3D.new()
	else:
		instance = Node3D.new()
	instance.name = node_name.replace(" ", "")
	instance.position = location
	var mesh_instance := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = height
	mesh.radial_segments = 16
	mesh_instance.mesh = mesh
	mesh_instance.material_override = material
	mesh_instance.rotation_degrees = rotation_degrees
	instance.add_child(mesh_instance)
	if collidable:
		var collision := CollisionShape3D.new()
		var shape := CylinderShape3D.new()
		shape.radius = radius
		shape.height = height
		collision.shape = shape
		collision.rotation_degrees = rotation_degrees
		instance.add_child(collision)
	add_child(instance)

func _add_omni_light(location: Vector3, color: Color, energy: float, range_value: float) -> void:
	var light := OmniLight3D.new()
	light.position = location
	light.light_color = color
	light.light_energy = energy
	light.omni_range = range_value
	light.shadow_enabled = false
	add_child(light)

func _procedural_material(color: Color, metallic: float, roughness: float, frequency: float, texture_scale: float, seed_value: int) -> StandardMaterial3D:
	var material := _material(color, metallic, roughness)
	var noise := FastNoiseLite.new()
	noise.seed = seed_value
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX
	noise.frequency = frequency
	noise.fractal_octaves = 3
	var albedo_noise := NoiseTexture2D.new()
	albedo_noise.width = 256
	albedo_noise.height = 256
	albedo_noise.seamless = true
	albedo_noise.noise = noise
	material.albedo_texture = albedo_noise
	material.uv1_triplanar = true
	material.uv1_scale = Vector3(texture_scale, texture_scale, texture_scale)
	var normal_noise := NoiseTexture2D.new()
	normal_noise.width = 256
	normal_noise.height = 256
	normal_noise.seamless = true
	normal_noise.as_normal_map = true
	normal_noise.normal_map_strength = 1.25
	normal_noise.noise = noise
	material.normal_texture = normal_noise
	return material

func _material(color: Color, metallic: float, roughness: float) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.metallic = metallic
	material.roughness = roughness
	return material

func _emission_material(color: Color, energy: float) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = color
	material.emission_enabled = true
	material.emission = color
	material.emission_energy_multiplier = energy
	return material

func _panel_style(color: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.corner_radius_top_left = 12
	style.corner_radius_top_right = 12
	style.corner_radius_bottom_left = 12
	style.corner_radius_bottom_right = 12
	style.content_margin_left = 14.0
	style.content_margin_right = 14.0
	style.content_margin_top = 12.0
	style.content_margin_bottom = 12.0
	style.border_width_left = 1
	style.border_width_right = 1
	style.border_width_top = 1
	style.border_width_bottom = 1
	style.border_color = Color(0.28, 0.40, 0.46, 0.55)
	return style

func _button_style(color: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.corner_radius_top_left = 9
	style.corner_radius_top_right = 9
	style.corner_radius_bottom_left = 9
	style.corner_radius_bottom_right = 9
	style.content_margin_left = 12.0
	style.content_margin_right = 12.0
	style.content_margin_top = 8.0
	style.content_margin_bottom = 8.0
	return style
