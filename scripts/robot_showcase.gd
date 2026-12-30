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
	var anchors: Array[Vector3] = [
		Vector3(-18.0, 0.0, -42.0),
		Vector3(18.0, 0.0, -112.0),
		Vector3(-19.0, 0.0, -188.0)
	]
	for i in range(anchors.size()):
		var robot := _make_robot(i)
		robot.position = anchors[i]
		robot.rotation.y = 0.18 if i % 2 == 0 else PI - 0.18
		add_child(robot)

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
	return root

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
