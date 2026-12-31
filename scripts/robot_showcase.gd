extends Node3D
## Original JOPAN RACING mech showcase.
## Lightweight procedural robots; no copyrighted character designs or external assets.

const ROBOT_PALETTES: Array[Color] = [
	Color(0.02, 0.42, 0.88),
	Color(0.88, 0.12, 0.055),
	Color(0.58, 0.22, 0.92)
]
const ACCENT_PALETTES: Array[Color] = [
	Color(0.02, 0.88, 1.0),
	Color(1.0, 0.62, 0.06),
	Color(0.12, 1.0, 0.68)
]

func _ready() -> void:
	call_deferred("_build_showcase")

func _build_showcase() -> void:
	# Keep the hero mechs close enough to be clearly visible from the opening camera.
	var anchors: Array[Vector3] = [
		Vector3(-14.0, 0.0, -24.0),
		Vector3(14.0, 0.0, -50.0),
		Vector3(-14.0, 0.0, -82.0)
	]
	for i in range(anchors.size()):
		var robot := _make_robot(i)
		robot.position = anchors[i]
		robot.rotation.y = 0.18 if i % 2 == 0 else PI - 0.18
		add_child(robot)
	_build_vehicle_displays()

func _build_vehicle_displays() -> void:
	var game := get_parent()
	if game == null:
		return
	# Static showcase vehicles make the two non-car classes unmistakable in the opening scene.
	var bike_display := Node3D.new()
	bike_display.name = "JOPAN_SUPERBIKE_SHOWCASE"
	bike_display.position = Vector3(14.0, 0.0, -28.0)
	bike_display.rotation.y = PI
	bike_display.scale = Vector3(1.18, 1.18, 1.18)
	add_child(bike_display)
	if game.has_method("_add_motorcycle_model"):
		game.call("_add_motorcycle_model", bike_display, Color(0.92, 0.035, 0.07), false)

	var aircraft_display := Node3D.new()
	aircraft_display.name = "JOPAN_AIR_RACER_SHOWCASE"
	aircraft_display.position = Vector3(-18.0, 8.5, -64.0)
	aircraft_display.rotation.y = PI
	aircraft_display.scale = Vector3(1.22, 1.22, 1.22)
	add_child(aircraft_display)
	if game.has_method("_add_aircraft_model"):
		game.call("_add_aircraft_model", aircraft_display, Color(0.02, 0.48, 0.98), false)

func _make_robot(index: int) -> Node3D:
	var root := Node3D.new()
	root.name = ["TITAN-01", "VOLT-02", "PHANTOM-03"][index]
	var armor := _material(ROBOT_PALETTES[index], 0.78, 0.2)
	var dark := _material(Color(0.018, 0.032, 0.055), 0.86, 0.28)
	var accent := _material(ACCENT_PALETTES[index], 0.48, 0.18)
	accent.emission_enabled = true
	accent.emission = ACCENT_PALETTES[index]
	accent.emission_energy_multiplier = 1.6
	var joint := _material(Color(0.12, 0.17, 0.23), 0.72, 0.36)

	# Tall armored torso and compact cockpit-like chest core.
	_add_box(root, Vector3(1.75, 2.05, 0.92), Vector3(0.0, 3.55, 0.0), armor)
	_add_box(root, Vector3(0.78, 0.78, 0.16), Vector3(0.0, 3.72, -0.49), accent)
	_add_box(root, Vector3(1.92, 0.34, 1.0), Vector3(0.0, 4.48, 0.0), dark)
	_add_box(root, Vector3(0.56, 0.46, 0.58), Vector3(0.0, 4.82, 0.02), armor)

	# Head, visor and side antennae.
	_add_box(root, Vector3(0.86, 0.76, 0.72), Vector3(0.0, 5.12, -0.02), dark)
	_add_box(root, Vector3(0.64, 0.17, 0.10), Vector3(0.0, 5.18, -0.40), accent)
	for side in [-1.0, 1.0]:
		_add_box(root, Vector3(0.22, 0.74, 0.26), Vector3(side * 0.55, 4.35, 0.0), armor)
		_add_box(root, Vector3(0.12, 0.55, 0.12), Vector3(side * 0.48, 5.62, 0.02), accent)

	# Broad shoulders, articulated arms and forearm guards.
	for side in [-1.0, 1.0]:
		_add_box(root, Vector3(0.92, 0.82, 0.96), Vector3(side * 1.32, 4.23, 0.0), armor)
		_add_box(root, Vector3(0.48, 1.12, 0.56), Vector3(side * 1.48, 3.30, -0.02), joint)
		_add_box(root, Vector3(0.62, 0.88, 0.68), Vector3(side * 1.48, 2.60, -0.12), armor)
		_add_box(root, Vector3(0.68, 0.18, 0.72), Vector3(side * 1.48, 2.98, -0.16), accent)
		_add_box(root, Vector3(0.50, 0.36, 0.48), Vector3(side * 1.48, 2.05, -0.08), dark)

	# Heavy legs with visible knee plates and wide feet.
	for side in [-1.0, 1.0]:
		_add_box(root, Vector3(0.72, 1.12, 0.78), Vector3(side * 0.55, 1.65, 0.02), armor)
		_add_box(root, Vector3(0.78, 0.40, 0.84), Vector3(side * 0.55, 1.72, -0.43), accent)
		_add_box(root, Vector3(0.78, 0.78, 0.86), Vector3(side * 0.55, 0.72, 0.02), joint)
		_add_box(root, Vector3(0.94, 0.34, 1.22), Vector3(side * 0.55, 0.20, -0.20), dark)
		_add_box(root, Vector3(0.76, 0.10, 0.82), Vector3(side * 0.55, 0.38, -0.55), armor)

	# Back-mounted twin energy modules make each silhouette recognizable.
	for side in [-1.0, 1.0]:
		_add_box(root, Vector3(0.42, 1.45, 0.48), Vector3(side * 0.62, 4.12, 0.62), dark)
		_add_box(root, Vector3(0.24, 0.72, 0.10), Vector3(side * 0.62, 4.20, 0.90), accent)

	# Small shoulder identity plate.
	_add_box(root, Vector3(0.72, 0.14, 0.08), Vector3(0.0, 4.62, -0.52), accent)

	# Sculpted hero details: illuminated chest reactor, layered shoulder fins and shin armor.
	var reactor := _add_ellipsoid(root, Vector3(0.34, 0.34, 0.13), Vector3(0.0, 3.72, -0.55), accent)
	reactor.name = "JopanEnergyCore"
	for side in [-1.0, 1.0]:
		var shoulder_fin := _add_box(root, Vector3(0.22, 0.16, 1.18), Vector3(side * 1.52, 4.55, 0.08), accent)
		shoulder_fin.rotation.z = side * -0.20
		var forearm_edge := _add_box(root, Vector3(0.10, 0.62, 0.72), Vector3(side * 1.78, 2.62, -0.34), dark)
		forearm_edge.rotation.z = side * 0.10
		_add_box(root, Vector3(0.16, 0.82, 0.12), Vector3(side * 0.55, 1.62, -0.88), accent)
		_add_box(root, Vector3(0.16, 0.54, 0.12), Vector3(side * 0.55, 0.70, -0.48), accent)
	# Twin glowing back thrusters and a heavier silhouette from the front.
	for side in [-1.0, 1.0]:
		var thruster := _add_ellipsoid(root, Vector3(0.22, 0.34, 0.16), Vector3(side * 0.62, 3.42, 0.92), accent)
		thruster.name = "MechBackThruster"

	# Premium hard-surface pass: layered chest plates, mechanical pistons and articulated joints.
	var armor_edge := _material(Color(0.30, 0.39, 0.49), 0.9, 0.24)
	var dark_recess := _material(Color(0.006, 0.012, 0.022), 0.55, 0.32)
	var warning := _material(Color(1.0, 0.22, 0.035), 0.42, 0.26)
	warning.emission_enabled = true
	warning.emission = Color(1.0, 0.075, 0.012)
	warning.emission_energy_multiplier = 0.65
	# Layered V-shaped chest armour and inset cooling channels.
	for side in [-1.0, 1.0]:
		var chest_plate := _add_box(root, Vector3(0.72, 0.58, 0.16), Vector3(side * 0.43, 3.94, -0.53), armor)
		chest_plate.rotation.z = side * -0.16
		var chest_edge := _add_box(root, Vector3(0.055, 0.48, 0.055), Vector3(side * 0.79, 3.92, -0.59), armor_edge)
		chest_edge.rotation.z = side * -0.16
		for vent_index in range(3):
			_add_box(root, Vector3(0.055, 0.24, 0.035), Vector3(side * (0.62 + float(vent_index) * 0.09), 3.48, -0.505), dark_recess)
		# Shoulder actuator caps and visible hydraulic piston rods.
		var shoulder_cap := _add_ellipsoid(root, Vector3(0.34, 0.34, 0.28), Vector3(side * 1.55, 4.38, -0.47), armor_edge)
		shoulder_cap.name = "ShoulderActuatorCap"
		var piston := MeshInstance3D.new()
		var piston_mesh := CylinderMesh.new()
		piston_mesh.top_radius = 0.075
		piston_mesh.bottom_radius = 0.075
		piston_mesh.height = 0.72
		piston.mesh = piston_mesh
		piston.material_override = armor_edge
		piston.position = Vector3(side * 1.48, 3.24, -0.40)
		piston.rotation_degrees.z = side * 8.0
		root.add_child(piston)
		# Knee pistons, shin vents and orange hazard tabs add readable mechanical scale.
		_add_box(root, Vector3(0.12, 0.42, 0.055), Vector3(side * 0.55, 1.08, -0.49), armor_edge)
		_add_box(root, Vector3(0.09, 0.20, 0.06), Vector3(side * 0.86, 1.72, -0.48), warning)
	# Forearm armour receives a layered outer shell and illuminated status strip.
	for side in [-1.0, 1.0]:
		var forearm_plate := _add_box(root, Vector3(0.18, 0.58, 0.78), Vector3(side * 1.81, 2.66, -0.18), armor_edge)
		forearm_plate.rotation.z = side * 0.08
		_add_box(root, Vector3(0.08, 0.36, 0.08), Vector3(side * 1.91, 2.65, -0.46), accent)
	# Neck collar, back stabilizer fins and a reinforced lower torso frame.
	_add_box(root, Vector3(0.92, 0.18, 0.72), Vector3(0.0, 4.66, 0.22), armor_edge)
	for side in [-1.0, 1.0]:
		var back_fin := _add_box(root, Vector3(0.14, 1.12, 0.78), Vector3(side * 1.02, 4.18, 0.82), dark)
		back_fin.rotation.z = side * -0.22
		_add_box(root, Vector3(0.62, 0.12, 0.18), Vector3(side * 0.48, 2.34, 0.02), armor_edge)
	return root

func _add_ellipsoid(parent: Node3D, dimensions: Vector3, position: Vector3, material: Material) -> MeshInstance3D:
	var mesh_instance := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = 0.5
	mesh.height = 1.0
	mesh.radial_segments = 20
	mesh.rings = 12
	mesh_instance.mesh = mesh
	mesh_instance.scale = dimensions * 2.0
	mesh_instance.position = position
	mesh_instance.material_override = material
	mesh_instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	parent.add_child(mesh_instance)
	return mesh_instance

func _material(color: Color, metallic: float, roughness: float) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.metallic = metallic
	material.roughness = roughness
	return material

func _add_box(parent: Node3D, dimensions: Vector3, position: Vector3, material: Material) -> MeshInstance3D:
	var mesh_instance := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = dimensions
	mesh_instance.mesh = mesh
	mesh_instance.position = position
	mesh_instance.material_override = material
	mesh_instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mesh_instance)
	return mesh_instance
