extends Node
## JOPAN RACING graphics pass: lightweight cinematic circuit architecture and lighting.
## Original runtime geometry; designed for the Godot Compatibility renderer on Android.

var game: Node3D
var graphics_root: Node3D

func _ready() -> void:
	game = get_parent() as Node3D
	call_deferred("_build_graphics")

func _build_graphics() -> void:
	if game == null or not is_instance_valid(game):
		return
	var root_value = game.get("race_environment_root")
	if not root_value is Node3D:
		return
	graphics_root = Node3D.new()
	graphics_root.name = "JopanGraphicsPass"
	root_value.add_child(graphics_root)
	_apply_cinematic_lighting()
	_build_overhead_gates()
	_build_track_edge_lighting()
	_build_start_line_details()

func _apply_cinematic_lighting() -> void:
	var world_value = game.get("world_environment")
	if world_value is WorldEnvironment and world_value.environment != null:
		var env: Environment = world_value.environment
		env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
		env.glow_enabled = true
		env.glow_intensity = 0.72
		env.glow_strength = 0.9
		env.glow_bloom = 0.12
		env.adjustment_enabled = true
		env.adjustment_brightness = 1.02
		env.adjustment_contrast = 1.16
		env.adjustment_saturation = 1.16
		env.fog_enabled = true
		env.fog_density = 0.00135
	var sun_value = game.get("world_sun")
	if sun_value is DirectionalLight3D:
		var sun := sun_value as DirectionalLight3D
		sun.shadow_enabled = true
		sun.directional_shadow_max_distance = 95.0
		sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
		sun.light_energy = minf(sun.light_energy, 1.15)
	var camera_value = game.get("camera")
	if camera_value is Camera3D:
		(camera_value as Camera3D).fov = 73.0

func _build_overhead_gates() -> void:
	var frame_mat := _mat(Color(0.018, 0.028, 0.048), 0.82, 0.24)
	var cyan := _emissive(Color(0.02, 0.72, 1.0), Color(0.0, 0.52, 1.0), 2.0)
	var red := _emissive(Color(1.0, 0.045, 0.075), Color(1.0, 0.012, 0.025), 1.65)
	var white := _emissive(Color(0.78, 0.9, 1.0), Color(0.3, 0.62, 1.0), 1.15)
	for index in range(4):
		var z := -82.0 - float(index) * 126.0
		_box(Vector3(0.34, 7.8, 0.34), Vector3(-12.5, 3.75, z), frame_mat)
		_box(Vector3(0.34, 7.8, 0.34), Vector3(12.5, 3.75, z), frame_mat)
		_box(Vector3(25.4, 0.48, 0.52), Vector3(0.0, 7.55, z), frame_mat)
		_box(Vector3(23.8, 0.075, 0.12), Vector3(0.0, 7.25, z - 0.29), cyan)
		_box(Vector3(0.12, 6.2, 0.10), Vector3(-12.25, 3.8, z - 0.23), red)
		_box(Vector3(0.12, 6.2, 0.10), Vector3(12.25, 3.8, z - 0.23), red)
		for lamp_index in range(8):
			var x := -7.0 + float(lamp_index) * 2.0
			_box(Vector3(0.72, 0.16, 0.26), Vector3(x, 7.16, z - 0.34), white if lamp_index % 2 == 0 else red)
		if index == 0 or index == 2:
			var beacon := OmniLight3D.new()
			beacon.name = "CircuitGateGlow"
			beacon.position = Vector3(0.0, 6.8, z - 1.0)
			beacon.light_color = Color(0.08, 0.48, 1.0) if index == 0 else Color(1.0, 0.08, 0.12)
			beacon.light_energy = 1.15
			beacon.omni_range = 18.0
			beacon.shadow_enabled = false
			graphics_root.add_child(beacon)

func _build_track_edge_lighting() -> void:
	var cyan := _emissive(Color(0.0, 0.38, 0.68), Color(0.0, 0.24, 0.72), 0.85)
	var warm := _emissive(Color(1.0, 0.34, 0.08), Color(0.9, 0.12, 0.015), 0.75)
	for side in [-1.0, 1.0]:
		_box(Vector3(0.10, 0.055, 560.0), Vector3(side * 10.86, 0.045, -235.0), cyan)
		for index in range(28):
			var z := -12.0 - float(index) * 19.0
			_box(Vector3(0.18, 0.12, 1.6), Vector3(side * 11.42, 0.58, z), warm if index % 2 == 0 else cyan)

func _build_start_line_details() -> void:
	var carbon := _mat(Color(0.012, 0.018, 0.03), 0.65, 0.3)
	var red := _emissive(Color(0.95, 0.025, 0.045), Color(1.0, 0.01, 0.025), 2.1)
	var cyan := _emissive(Color(0.02, 0.72, 1.0), Color(0.0, 0.55, 1.0), 1.7)
	_box(Vector3(22.0, 0.08, 1.25), Vector3(0.0, 0.035, -9.0), carbon)
	for stripe in range(22):
		var x := -10.0 + float(stripe) * 0.95
		_box(Vector3(0.72, 0.025, 0.82), Vector3(x, 0.09, -9.0), red if stripe % 2 == 0 else cyan)

func _box(size: Vector3, position: Vector3, material: StandardMaterial3D) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	instance.mesh = mesh
	instance.material_override = material
	instance.position = position
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	graphics_root.add_child(instance)
	return instance

func _mat(color: Color, metallic: float, roughness: float) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.metallic = metallic
	material.roughness = roughness
	return material

func _emissive(color: Color, emission: Color, strength: float) -> StandardMaterial3D:
	var material := _mat(color, 0.35, 0.22)
	material.emission_enabled = true
	material.emission = emission
	material.emission_energy_multiplier = strength
	return material
