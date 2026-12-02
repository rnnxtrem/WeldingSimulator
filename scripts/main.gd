extends Node3D

const FLOOR_SIZE := Vector3(18.0, 0.2, 18.0)
const MOVE_SPEED := 3.2
const JOYSTICK_RADIUS := 85.0
const LOOK_SENSITIVITY := 0.004

var camera: Camera3D
var player: Node3D
var move_touch_id := -1
var look_touch_id := -1
var move_origin := Vector2.ZERO
var move_vector := Vector2.ZERO
var pitch := deg_to_rad(-13.0)
var yaw := 0.0

func _ready() -> void:
	_build_environment()
	_build_workshop()
	_build_player_view()
	_build_hud()

func _process(delta: float) -> void:
	_update_movement(delta)

func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed:
			if event.position.x < get_viewport().get_visible_rect().size.x * 0.5 and move_touch_id == -1:
				move_touch_id = event.index
				move_origin = event.position
				move_vector = Vector2.ZERO
			elif look_touch_id == -1:
				look_touch_id = event.index
		else:
			if event.index == move_touch_id:
				move_touch_id = -1
				move_vector = Vector2.ZERO
			if event.index == look_touch_id:
				look_touch_id = -1
	elif event is InputEventScreenDrag:
		if event.index == move_touch_id:
			move_vector = (event.position - move_origin) / JOYSTICK_RADIUS
			move_vector = move_vector.limit_length(1.0)
		elif event.index == look_touch_id:
			_apply_look(event.relative)
	elif event is InputEventMouseMotion and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		_apply_look(event.relative)

func _apply_look(relative: Vector2) -> void:
	yaw -= relative.x * LOOK_SENSITIVITY
	pitch = clamp(pitch - relative.y * LOOK_SENSITIVITY, deg_to_rad(-75.0), deg_to_rad(55.0))
	player.rotation.y = yaw
	camera.rotation.x = pitch

func _update_movement(delta: float) -> void:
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
	var direction := (player.transform.basis * Vector3(input_vector.x, 0.0, input_vector.y)).normalized()
	player.position += direction * MOVE_SPEED * delta

func _build_environment() -> void:
	var world := WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color(0.075, 0.085, 0.10)
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.62, 0.66, 0.72)
	environment.ambient_light_energy = 0.65
	world.environment = environment
	add_child(world)

	var key_light := DirectionalLight3D.new()
	key_light.rotation_degrees = Vector3(-48.0, -28.0, 0.0)
	key_light.light_energy = 1.35
	key_light.shadow_enabled = true
	add_child(key_light)

func _build_workshop() -> void:
	_add_box("Floor", FLOOR_SIZE, Vector3(0.0, -0.12, 0.0), Color(0.16, 0.18, 0.20))
	_add_box("Rear wall", Vector3(18.0, 5.0, 0.2), Vector3(0.0, 2.4, -7.0), Color(0.20, 0.22, 0.24))
	_add_box("Workbench top", Vector3(3.2, 0.16, 1.8), Vector3(0.0, 0.92, 0.0), Color(0.12, 0.14, 0.16))
	for x in [-1.35, 1.35]:
		for z in [-0.68, 0.68]:
			_add_box("Workbench leg", Vector3(0.14, 0.9, 0.14), Vector3(x, 0.43, z), Color(0.09, 0.10, 0.11))
	_add_box("Practice steel plate", Vector3(1.5, 0.055, 0.62), Vector3(0.0, 1.03, -0.05), Color(0.42, 0.46, 0.49))
	_add_box("Welding machine body", Vector3(0.72, 0.95, 0.62), Vector3(-2.35, 0.62, -1.1), Color(0.12, 0.24, 0.31))
	_add_box("Machine control panel", Vector3(0.56, 0.28, 0.035), Vector3(-2.35, 0.82, -0.775), Color(0.035, 0.045, 0.05))
	_add_box("Torch stand base", Vector3(0.42, 0.08, 0.42), Vector3(2.1, 1.0, -1.0), Color(0.12, 0.13, 0.14))
	_add_box("Torch stand post", Vector3(0.07, 0.75, 0.07), Vector3(2.1, 1.4, -1.0), Color(0.20, 0.22, 0.23))

func _build_player_view() -> void:
	player = Node3D.new()
	player.name = "Player"
	player.position = Vector3(0.0, 0.0, 4.8)
	add_child(player)
	camera = Camera3D.new()
	camera.name = "PlayerCamera"
	camera.position = Vector3(0.0, 2.15, 0.0)
	camera.rotation.x = pitch
	camera.current = true
	camera.fov = 72.0
	player.add_child(camera)

func _build_hud() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var panel := PanelContainer.new()
	panel.position = Vector2(20.0, 18.0)
	panel.custom_minimum_size = Vector2(330.0, 92.0)
	layer.add_child(panel)
	var column := VBoxContainer.new()
	panel.add_child(column)
	var heading := Label.new()
	heading.text = "WELDING SIMULATOR"
	heading.add_theme_font_size_override("font_size", 21)
	column.add_child(heading)
	var status := Label.new()
	status.text = "TOQUE ESQUERDA: MOVER  •  ARRASTE DIREITA: OLHAR"
	status.add_theme_font_size_override("font_size", 12)
	column.add_child(status)

	var move_hint := Label.new()
	move_hint.text = "◉\nMOVER"
	move_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	move_hint.add_theme_font_size_override("font_size", 23)
	move_hint.modulate = Color(1.0, 1.0, 1.0, 0.55)
	move_hint.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	move_hint.position = Vector2(25.0, -115.0)
	move_hint.size = Vector2(110.0, 95.0)
	move_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(move_hint)

	var look_hint := Label.new()
	look_hint.text = "ARRASTE\nOLHAR"
	look_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	look_hint.add_theme_font_size_override("font_size", 18)
	look_hint.modulate = Color(1.0, 1.0, 1.0, 0.55)
	look_hint.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	look_hint.position = Vector2(-135.0, -110.0)
	look_hint.size = Vector2(110.0, 90.0)
	look_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(look_hint)

func _add_box(node_name: String, size: Vector3, location: Vector3, color: Color) -> void:
	var body := StaticBody3D.new()
	body.name = node_name.replace(" ", "")
	body.position = location
	var mesh_instance := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh_instance.mesh = mesh
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.78
	mesh_instance.material_override = material
	body.add_child(mesh_instance)
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	collision.shape = shape
	body.add_child(collision)
	add_child(body)
