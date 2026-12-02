extends Node3D

const FLOOR_SIZE := Vector3(18.0, 0.2, 18.0)

var camera: Camera3D
var status_label: Label

func _ready() -> void:
	_build_environment()
	_build_workshop()
	_build_player_view()
	_build_hud()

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

	# Workbench frame and top.
	_add_box("Workbench top", Vector3(3.2, 0.16, 1.8), Vector3(0.0, 0.92, 0.0), Color(0.12, 0.14, 0.16))
	for x in [-1.35, 1.35]:
		for z in [-0.68, 0.68]:
			_add_box("Workbench leg", Vector3(0.14, 0.9, 0.14), Vector3(x, 0.43, z), Color(0.09, 0.10, 0.11))

	# Steel plate used as the first practice workpiece.
	_add_box("Practice steel plate", Vector3(1.5, 0.055, 0.62), Vector3(0.0, 1.03, -0.05), Color(0.42, 0.46, 0.49))

	# Welding power source and a simple torch stand.
	_add_box("Welding machine body", Vector3(0.72, 0.95, 0.62), Vector3(-2.35, 0.62, -1.1), Color(0.12, 0.24, 0.31))
	_add_box("Machine control panel", Vector3(0.56, 0.28, 0.035), Vector3(-2.35, 0.82, -0.775), Color(0.035, 0.045, 0.05))
	_add_box("Torch stand base", Vector3(0.42, 0.08, 0.42), Vector3(2.1, 1.0, -1.0), Color(0.12, 0.13, 0.14))
	_add_box("Torch stand post", Vector3(0.07, 0.75, 0.07), Vector3(2.1, 1.4, -1.0), Color(0.20, 0.22, 0.23))

func _build_player_view() -> void:
	camera = Camera3D.new()
	camera.name = "PlayerCamera"
	camera.position = Vector3(0.0, 2.15, 4.8)
	camera.rotation_degrees = Vector3(-13.0, 0.0, 0.0)
	camera.current = true
	camera.fov = 72.0
	add_child(camera)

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

	status_label = Label.new()
	status_label.text = "OFICINA DE TREINAMENTO  •  PROTÓTIPO"
	status_label.add_theme_font_size_override("font_size", 13)
	column.add_child(status_label)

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
