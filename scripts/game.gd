extends Node3D
## JOPAN RACING — arcade driving prototype for Android and desktop.
## World geometry is generated at runtime so the repository stays lightweight.

const TRACK_LENGTH: float = 560.0
const ROAD_WIDTH: float = 22.0
const MAX_SPEED: float = 72.0
const ACCELERATION: float = 25.0
const BRAKING: float = 48.0
const STEERING: float = 18.0
# Hypercar setup translated from Unity to Godot's CharacterBody controller.
const HYPERCAR_STEER_ANGLE: float = 26.0
const HYPERCAR_DOWNFORCE: float = 120.0
const HYPERCAR_BRAKE_DECELERATION: float = 48.0
const UPGRADE_COSTS: Array[int] = [500, 1000, 1800]
const UPGRADE_MAX_LEVEL: int = 3
const RIVAL_MIN_SPEED: float = 34.0
const RIVAL_MAX_SPEED: float = 58.0
const CAR_PAINTS: Array[Color] = [Color(1.0, 1.0, 1.0), Color(0.0, 0.72, 0.95), Color(0.95, 0.12, 0.08), Color(0.62, 0.18, 1.0)]
const CAR_PAINT_NAMES: Array[String] = ["أبيض ثلجي", "أزرق كهربائي", "أحمر سباق", "بنفسجي"]
const CAR_NAMES: Array[String] = ["جوبان فورتكس", "ديزرت جي تي", "أبيكس إكس"]
const CAR_COSTS: Array[int] = [0, 1500, 3500]
const RACE_EVENT_NAMES: Array[String] = ["كأس المبتدئين  •  الصحراء", "دوري المحترفين  •  الساحل", "تحدي النخبة  •  الجبال"]
const RACE_EVENT_BUTTON_NAMES: Array[String] = ["مبتدئون / الصحراء", "محترفون / الساحل", "النخبة / الجبال"]
const RACE_EVENT_REWARD_MULTIPLIERS: Array[float] = [1.0, 1.5, 2.0]
const RACE_EVENT_RIVAL_SPEEDS: Array[Vector2] = [Vector2(34.0, 58.0), Vector2(42.0, 64.0), Vector2(50.0, 70.0)]

var robot_visual: Node3D
var robot_mode: bool = false
var transform_button: Button
var car: CharacterBody3D
var car_visual: Node3D
var camera_rig: Node3D
var camera: Camera3D
var nitro_particles: GPUParticles3D
var drift_particles: GPUParticles3D
var brake_lights: Array[MeshInstance3D] = []
var wheel_assemblies: Array[Node3D] = []
var impact_particles: GPUParticles3D
var speed_mps: float = 0.0
var nitro: float = 100.0
var distance_done: float = 0.0
var race_finished: bool = false
var race_started: bool = false
var start_lamps: Array[MeshInstance3D] = []
var countdown_remaining: float = 3.0
var touch_left: bool = false
var touch_right: bool = false
var touch_accel: bool = false
var touch_brake: bool = false
var touch_nitro: bool = false
var touch_drift: bool = false
var touch_climb: bool = false
var touch_descend: bool = false
var flight_altitude: float = 3.0
var climb_button: Button
var dive_button: Button
var drifting: bool = false
# Smoothed steering and yaw inertia, adapted for JOPAN's CharacterBody controller.
var steering_smoothed: float = 0.0
var drift_yaw: float = 0.0
var rivals: Array[Node3D] = []
var rival_speeds: Array[float] = []
var rival_lane_targets: Array[float] = []
var rival_decision_timers: Array[float] = []
var speed_label: Label
var distance_label: Label
var status_label: Label
var nitro_bar: ProgressBar
var checkpoint_label: Label
var rank_label: Label
var checkpoint_index: int = 0
var collision_cooldown: float = 0.0
var collision_flash_time: float = 0.0
var rng := RandomNumberGenerator.new()
var race_paused: bool = false
var pause_button: Button
var pause_overlay: Control
var main_menu_overlay: Control
var garage_overlay: Control
var selected_paint: int = 1
var selected_car: int = 0
var selected_race_event: int = 0
var formula_one_mode: bool = false
var vehicle_class: int = 0 # 0 GT, 1 Formula 1, 2 superbike, 3 aircraft
var race_mode_button: Button
var hud_vehicle_button: Button
var race_environment_root: Node3D
var world_environment: WorldEnvironment
var world_sky_material: ProceduralSkyMaterial
var world_sun: DirectionalLight3D
var race_event_buttons: Array[Button] = []
var unlocked_cars: Array[int] = [0]
var car_style_details: Node3D
var engine_upgrade: int = 0
var handling_upgrade: int = 0
var nitro_upgrade: int = 0
var coins: int = 0
var races_completed: int = 0
var best_rank: int = 8
var best_distance: float = 0.0
var career_label: Label
var engine_audio_player: AudioStreamPlayer
var engine_audio_playback: AudioStreamGeneratorPlayback
var engine_audio_phase: float = 0.0
var skid_audio_phase: float = 0.0
var impact_audio_timer: float = 0.0
var car_damage: float = 0.0
var damage_marks: Array[MeshInstance3D] = []

var mat_asphalt := StandardMaterial3D.new()
var mat_line := StandardMaterial3D.new()
var mat_barrier := StandardMaterial3D.new()
var mat_car := StandardMaterial3D.new()
var mat_glass := StandardMaterial3D.new()
var mat_wheel := StandardMaterial3D.new()

func _ready() -> void:
	rng.seed = 20261222
	_load_career_save()
	_setup_materials()
	_setup_world()
	_create_race_environment()
	_build_track()
	_build_player()
	_build_opponents()
	_build_finish_gate()
	_build_checkpoints()
	_build_start_lights()
	_build_hud()
	_build_main_menu()
	_build_garage()
	race_paused = true
	_update_start_lights()
	_setup_input()
	_setup_engine_audio()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func _setup_materials() -> void:
	mat_asphalt.albedo_color = Color(0.075, 0.09, 0.12)
	mat_asphalt.roughness = 0.94
	mat_line.albedo_color = Color(0.88, 0.91, 0.94)
	mat_line.roughness = 0.8
	mat_barrier.albedo_color = Color(0.13, 0.22, 0.31)
	mat_barrier.metallic = 0.35
	mat_car.albedo_color = Color(0.0, 0.72, 0.95)
	mat_car.metallic = 0.72
	mat_car.roughness = 0.24
	mat_glass.albedo_color = Color(0.025, 0.09, 0.14)
	mat_glass.metallic = 0.35
	mat_glass.roughness = 0.12
	mat_wheel.albedo_color = Color(0.018, 0.022, 0.03)
	mat_wheel.roughness = 0.98

func _setup_world() -> void:
	world_environment = WorldEnvironment.new()
	world_environment.name = "RaceWorldEnvironment"
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	world_sky_material = ProceduralSkyMaterial.new()
	sky.sky_material = world_sky_material
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.fog_enabled = true
	env.fog_sun_scatter = 0.12
	world_environment.environment = env
	add_child(world_environment)

	world_sun = DirectionalLight3D.new()
	world_sun.name = "RaceSun"
	world_sun.rotation_degrees = Vector3(-48.0, -28.0, 0.0)
	world_sun.shadow_enabled = false
	add_child(world_sun)
	_update_world_atmosphere()

func _update_world_atmosphere() -> void:
	if world_environment == null or world_environment.environment == null or world_sky_material == null or world_sun == null:
		return
	var env := world_environment.environment
	match selected_race_event:
		0:
			# Warm desert: amber horizon, sunlit sand and soft warm haze.
			world_sky_material.sky_top_color = Color(0.035, 0.12, 0.23)
			world_sky_material.sky_horizon_color = Color(0.82, 0.48, 0.25)
			world_sky_material.ground_bottom_color = Color(0.12, 0.10, 0.09)
			world_sky_material.ground_horizon_color = Color(0.42, 0.29, 0.20)
			env.ambient_light_color = Color(0.72, 0.58, 0.43)
			env.ambient_light_energy = 0.78
			env.fog_light_color = Color(0.72, 0.47, 0.31)
			env.fog_density = 0.0018
			world_sun.light_color = Color(1.0, 0.78, 0.58)
			world_sun.light_energy = 1.25
		1:
			# Coast: brighter blue sky and turquoise sea haze.
			world_sky_material.sky_top_color = Color(0.035, 0.24, 0.39)
			world_sky_material.sky_horizon_color = Color(0.34, 0.72, 0.78)
			world_sky_material.ground_bottom_color = Color(0.035, 0.16, 0.20)
			world_sky_material.ground_horizon_color = Color(0.28, 0.52, 0.52)
			env.ambient_light_color = Color(0.48, 0.72, 0.82)
			env.ambient_light_energy = 0.88
			env.fog_light_color = Color(0.34, 0.68, 0.75)
			env.fog_density = 0.00135
			world_sun.light_color = Color(0.72, 0.90, 1.0)
			world_sun.light_energy = 1.18
		2:
			# Mountains: cool high-altitude light and a denser blue-grey horizon.
			world_sky_material.sky_top_color = Color(0.045, 0.10, 0.20)
			world_sky_material.sky_horizon_color = Color(0.43, 0.58, 0.70)
			world_sky_material.ground_bottom_color = Color(0.10, 0.14, 0.19)
			world_sky_material.ground_horizon_color = Color(0.28, 0.37, 0.44)
			env.ambient_light_color = Color(0.58, 0.68, 0.82)
			env.ambient_light_energy = 0.82
			env.fog_light_color = Color(0.43, 0.57, 0.68)
			env.fog_density = 0.0027
			world_sun.light_color = Color(0.72, 0.82, 0.96)
			world_sun.light_energy = 1.08

func _create_race_environment() -> void:
	race_environment_root = Node3D.new()
	race_environment_root.name = "RaceEnvironment"
	add_child(race_environment_root)

func _build_track() -> void:
	var ground_color := Color(0.36, 0.25, 0.16) if selected_race_event == 0 else (Color(0.72, 0.58, 0.37) if selected_race_event == 1 else Color(0.31, 0.34, 0.37))
	var barrier_color := Color(0.13, 0.22, 0.31) if selected_race_event == 0 else (Color(0.10, 0.28, 0.36) if selected_race_event == 1 else Color(0.24, 0.27, 0.31))
	var scenery_barrier := _make_material(barrier_color, 0.35, 0.58)
	_add_box(race_environment_root, Vector3(ROAD_WIDTH, 0.3, TRACK_LENGTH + 180.0), Vector3(0, -0.18, -TRACK_LENGTH * 0.42), mat_asphalt)
	_add_box(race_environment_root, Vector3(250.0, 0.12, TRACK_LENGTH + 220.0), Vector3(0, -0.42, -TRACK_LENGTH * 0.42), _make_material(ground_color))
	for side in [-1.0, 1.0]:
		var barrier_pos := Vector3(side * 11.5, 0.22, -TRACK_LENGTH * 0.42)
		_add_box(race_environment_root, Vector3(0.5, 0.85, TRACK_LENGTH + 160.0), barrier_pos, scenery_barrier)
		_add_static_box(race_environment_root, Vector3(0.5, 0.85, TRACK_LENGTH + 160.0), barrier_pos)
		_add_box(race_environment_root, Vector3(0.16, 0.16, TRACK_LENGTH + 160.0), Vector3(side * 11.15, 0.72, -TRACK_LENGTH * 0.42), mat_line)
	for mark_index in range(42):
		var z := -float(mark_index) * 14.0 - 6.0
		for lane_x in [-3.7, 3.7]:
			_add_box(race_environment_root, Vector3(0.16, 0.025, 6.0), Vector3(lane_x, 0.0, z), mat_line)
		_add_box(race_environment_root, Vector3(0.5, 0.035, 0.8), Vector3(0, 0.01, z - 5.0), _make_material(Color(0.95, 0.66, 0.18)))

	# Alternating racing kerbs add clear edge definition and a more authentic circuit feel.
	var kerb_red := _make_material(Color(0.82, 0.12, 0.075), 0.08, 0.72)
	var kerb_light := _make_material(Color(0.88, 0.86, 0.78), 0.02, 0.78)
	for kerb_index in range(68):
		var kerb_z := -float(kerb_index) * 10.0 - 2.0
		var kerb_material := kerb_red if kerb_index % 2 == 0 else kerb_light
		for side in [-1.0, 1.0]:
			var kerb := _add_box(race_environment_root, Vector3(1.0, 0.055, 4.6), Vector3(side * 9.85, 0.015, kerb_z), kerb_material)
			kerb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	if selected_race_event == 0:
		_build_desert_city()
		_build_trackside_details()
		_build_renewable_landmarks()
	elif selected_race_event == 1:
		_build_coastal_scenery()
	else:
		_build_mountain_scenery()

func _build_desert_city() -> void:
	var building_colors: Array[Color] = [
		Color(0.42, 0.31, 0.23), Color(0.55, 0.39, 0.27),
		Color(0.30, 0.36, 0.39), Color(0.62, 0.48, 0.34)
	]
	for index in range(52):
		var side := -1.0 if index % 2 == 0 else 1.0
		var z := -float(index) * 11.0 - 18.0
		var width := rng.randf_range(7.0, 15.0)
		var height := rng.randf_range(8.0, 28.0)
		var depth := rng.randf_range(8.0, 17.0)
		var building := _add_box(race_environment_root, Vector3(width, height, depth), Vector3(side * rng.randf_range(22.0, 42.0), height * 0.5 - 0.35, z), _make_material(building_colors[rng.randi_range(0, building_colors.size() - 1)]))
		building.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		_add_box(race_environment_root, Vector3(width * 0.82, 0.18, 0.2), Vector3(building.position.x, height * 0.68, z - depth * 0.51), _make_material(Color(0.06, 0.15, 0.20)))
		if index % 3 == 0:
			_add_box(race_environment_root, Vector3(2.0, 1.0, 1.2), Vector3(side * 15.0, 0.5, z - 3.0), _make_material(Color(0.76, 0.42, 0.16)))


func _build_trackside_details() -> void:
	# Scenic roadside kit: desert ridgelines, reflective barriers and cyan race lighting.
	var sand_material := _make_material(Color(0.48, 0.31, 0.18), 0.0, 1.0)
	var dune_material := _make_material(Color(0.62, 0.39, 0.22), 0.0, 1.0)
	var rock_material := _make_material(Color(0.29, 0.23, 0.19), 0.0, 1.0)
	var hazard_dark := _make_material(Color(0.035, 0.055, 0.07), 0.25, 0.55)
	var hazard_gold := _make_material(Color(1.0, 0.55, 0.08), 0.25, 0.38)
	var cyan_light := _make_material(Color(0.0, 0.62, 0.9), 0.25, 0.22)
	cyan_light.emission_enabled = true
	cyan_light.emission = Color(0.0, 0.48, 1.0)
	cyan_light.emission_energy_multiplier = 1.6

	# Distant sculpted desert ridges give the horizon depth without heavy terrain meshes.
	for index in range(18):
		var side := -1.0 if index % 2 == 0 else 1.0
		var z := -float(index) * 34.0 - 20.0
		var ridge := MeshInstance3D.new()
		var ridge_mesh := SphereMesh.new()
		ridge_mesh.radius = 1.0
		ridge_mesh.height = 2.0
		ridge.mesh = ridge_mesh
		ridge.material_override = dune_material if index % 3 == 0 else sand_material
		ridge.position = Vector3(side * (58.0 + float(index % 3) * 5.0), -1.8, z)
		ridge.scale = Vector3(25.0 + float(index % 4) * 4.0, 5.5 + float(index % 3), 19.0)
		race_environment_root.add_child(ridge)

		# A few dark rock formations break up the dune silhouette.
		if index % 3 == 1:
			var rock := MeshInstance3D.new()
			var rock_mesh := SphereMesh.new()
			rock_mesh.radius = 1.0
			rock_mesh.height = 1.5
			rock.mesh = rock_mesh
			rock.material_override = rock_material
			rock.position = Vector3(side * 35.0, 1.0, z - 8.0)
			rock.scale = Vector3(4.0, 2.8, 5.0)
			race_environment_root.add_child(rock)

	# Repeating reflective blocks and roadside racing lamps establish track rhythm.
	# Low cyan edge guides and warm shoulder markers create a stronger racing line.
	var edge_glow := _make_material(Color(0.0, 0.38, 0.62), 0.2, 0.3)
	edge_glow.emission_enabled = true
	edge_glow.emission = Color(0.0, 0.34, 0.82)
	edge_glow.emission_energy_multiplier = 0.75
	var shoulder_mat := _make_material(Color(0.31, 0.20, 0.13), 0.0, 1.0)
	for side in [-1.0, 1.0]:
		_add_box(race_environment_root, Vector3(1.35, 0.035, TRACK_LENGTH + 150.0), Vector3(side * 12.35, -0.20, -TRACK_LENGTH * 0.42), shoulder_mat)
		_add_box(race_environment_root, Vector3(0.075, 0.055, TRACK_LENGTH + 150.0), Vector3(side * 10.72, 0.025, -TRACK_LENGTH * 0.42), edge_glow)
	for index in range(40):
		var z := -float(index) * 14.0 - 4.0
		for side in [-1.0, 1.0]:
			var reflector := _add_box(race_environment_root, Vector3(0.18, 0.24, 1.25), Vector3(side * 11.22, 0.72, z), hazard_gold if index % 2 == 0 else hazard_dark)
			reflector.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			if index % 2 == 0:
				var guide := _add_box(race_environment_root, Vector3(0.07, 0.07, 2.4), Vector3(side * 10.72, 0.06, z - 1.0), edge_glow)
				guide.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	for index in range(14):
		var z := -float(index) * 42.0 - 12.0
		for side in [-1.0, 1.0]:
			var x: float = float(side) * 13.4
			var pole := _add_box(race_environment_root, Vector3(0.18, 7.2, 0.18), Vector3(x, 3.6, z), hazard_dark)
			pole.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var arm := _add_box(race_environment_root, Vector3(1.55, 0.16, 0.18), Vector3(x - side * 0.68, 7.05, z), hazard_dark)
			arm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var lamp := _add_box(race_environment_root, Vector3(0.52, 0.12, 0.42), Vector3(x - side * 1.25, 6.94, z), cyan_light)
			lamp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	# Three branded overhead markers make checkpoints easier to read at speed.
	for gate_index in range(3):
		var z := -140.0 * float(gate_index + 1)
		var sign_mat := _make_material(Color(0.015, 0.08, 0.13), 0.45, 0.24)
		_add_box(race_environment_root, Vector3(7.8, 0.72, 0.22), Vector3(0, 6.6, z), sign_mat)
		_add_box(race_environment_root, Vector3(0.10, 0.10, 0.28), Vector3(-3.55, 6.6, z - 0.16), cyan_light)
		_add_box(race_environment_root, Vector3(0.10, 0.10, 0.28), Vector3(3.55, 6.6, z - 0.16), cyan_light)


func _build_renewable_landmarks() -> void:
	# Distant solar arrays and wind turbines give the desert circuit a distinct clean-energy skyline.
	var panel_mat := _make_material(Color(0.025, 0.12, 0.20), 0.72, 0.24)
	var panel_grid_mat := _make_material(Color(0.12, 0.42, 0.58), 0.55, 0.32)
	var tower_mat := _make_material(Color(0.72, 0.76, 0.78), 0.48, 0.38)
	var blade_mat := _make_material(Color(0.86, 0.88, 0.87), 0.32, 0.42)

	# Solar farms sit well beyond the barriers so they remain scenery, not driving obstacles.
	for farm_index in range(8):
		var side := -1.0 if farm_index % 2 == 0 else 1.0
		var base_z := -float(farm_index) * 68.0 - 32.0
		for row_index in range(2):
			for panel_index in range(5):
				var panel := _add_box(
					race_environment_root,
					Vector3(3.2, 0.12, 2.0),
					Vector3(side * (31.0 + float(row_index) * 4.0), 1.65, base_z - float(panel_index) * 4.2),
					panel_mat
				)
				panel.rotation.x = -0.22
				panel.rotation.z = side * 0.035
				panel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				var grid := _add_box(
					race_environment_root,
					Vector3(3.23, 0.025, 0.035),
					panel.position + Vector3(0.0, 0.075, 0.0),
					panel_grid_mat
				)
				grid.rotation = panel.rotation
				grid.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	# Tall, low-poly turbines form a readable silhouette against the warm desert sky.
	for turbine_index in range(7):
		var side := -1.0 if turbine_index % 2 == 0 else 1.0
		var turbine_z := -float(turbine_index) * 82.0 - 55.0
		var tower := MeshInstance3D.new()
		var tower_mesh := CylinderMesh.new()
		tower_mesh.top_radius = 0.22
		tower_mesh.bottom_radius = 0.48
		tower_mesh.height = 17.0
		tower.mesh = tower_mesh
		tower.material_override = tower_mat
		tower.position = Vector3(side * 72.0, 8.5, turbine_z)
		tower.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		race_environment_root.add_child(tower)
		var hub_position := Vector3(side * 72.0, 17.0, turbine_z)
		var hub := MeshInstance3D.new()
		var hub_mesh := SphereMesh.new()
		hub_mesh.radius = 0.72
		hub_mesh.height = 1.44
		hub.mesh = hub_mesh
		hub.material_override = blade_mat
		hub.position = hub_position
		race_environment_root.add_child(hub)
		for blade_index in range(3):
			var blade := _add_box(
				race_environment_root,
				Vector3(0.34, 6.8, 0.42),
				hub_position + Vector3(0.0, 3.5, 0.0),
				blade_mat
			)
			blade.rotation.z = float(blade_index) * TAU / 3.0
			blade.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _build_coastal_scenery() -> void:
	# Blue ocean planes and warm beaches frame a dedicated coastal racing route.
	var ocean_material := _make_material(Color(0.015, 0.24, 0.38), 0.18, 0.32)
	var deep_ocean_material := _make_material(Color(0.008, 0.095, 0.20), 0.12, 0.4)
	var beach_material := _make_material(Color(0.78, 0.66, 0.43), 0.0, 1.0)
	var palm_trunk_material := _make_material(Color(0.30, 0.18, 0.095), 0.0, 0.92)
	var palm_leaf_material := _make_material(Color(0.08, 0.28, 0.18), 0.0, 0.86)
	var coastal_rock_material := _make_material(Color(0.34, 0.39, 0.40), 0.0, 0.96)
	_add_box(race_environment_root, Vector3(120.0, 0.18, TRACK_LENGTH + 240.0), Vector3(-82.0, -0.52, -TRACK_LENGTH * 0.42), ocean_material)
	_add_box(race_environment_root, Vector3(120.0, 0.18, TRACK_LENGTH + 240.0), Vector3(82.0, -0.52, -TRACK_LENGTH * 0.42), deep_ocean_material)
	for side in [-1.0, 1.0]:
		_add_box(race_environment_root, Vector3(30.0, 0.10, TRACK_LENGTH + 200.0), Vector3(side * 23.0, -0.34, -TRACK_LENGTH * 0.42), beach_material)
		for index in range(15):
			var z := -float(index) * 37.0 - 16.0
			var x: float = float(side) * (30.0 + float(index % 3) * 4.0)
			var trunk := _add_box(race_environment_root, Vector3(0.48, 6.0, 0.48), Vector3(x, 2.7, z), palm_trunk_material)
			trunk.rotation.z = side * 0.10
			for leaf_index in range(5):
				var leaf := _add_box(race_environment_root, Vector3(0.42, 0.20, 4.8), Vector3(x + side * 0.2, 5.7, z), palm_leaf_material)
				leaf.rotation.y = float(leaf_index) * TAU / 5.0
				leaf.rotation.x = -0.18
				leaf.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for rock_index in range(12):
			var rock := _add_ellipsoid(race_environment_root, Vector3(5.0, 2.4, 4.2), Vector3(side * (44.0 + float(rock_index % 3) * 5.0), -0.2, -float(rock_index) * 46.0 - 22.0), coastal_rock_material)
			rock.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Small wave crests provide a readable ocean horizon without expensive water simulation.
	var wave_material := _make_material(Color(0.18, 0.72, 0.82), 0.08, 0.24)
	wave_material.emission_enabled = true
	wave_material.emission = Color(0.02, 0.18, 0.25)
	wave_material.emission_energy_multiplier = 0.35
	for wave_index in range(28):
		var wave_z := -float(wave_index) * 21.0 - 8.0
		for side in [-1.0, 1.0]:
			var wave := _add_box(race_environment_root, Vector3(10.0 + float(wave_index % 3) * 4.0, 0.035, 0.22), Vector3(side * 83.0, -0.38, wave_z), wave_material)
			wave.rotation.y = side * 0.06
			wave.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Coastal lighting uses clean turquoise accents instead of the desert's amber markers.
	var beacon_material := _make_material(Color(0.02, 0.62, 0.78), 0.2, 0.25)
	beacon_material.emission_enabled = true
	beacon_material.emission = Color(0.0, 0.48, 0.72)
	beacon_material.emission_energy_multiplier = 1.1
	for index in range(12):
		var z := -float(index) * 48.0 - 24.0
		for side in [-1.0, 1.0]:
			_add_box(race_environment_root, Vector3(0.22, 5.0, 0.22), Vector3(side * 14.0, 2.5, z), coastal_rock_material)
			_add_box(race_environment_root, Vector3(0.72, 0.18, 0.72), Vector3(side * 14.0, 5.0, z), beacon_material)

func _build_mountain_scenery() -> void:
	# Layered rocky peaks and high-altitude snow caps define the elite mountain route.
	var cliff_material := _make_material(Color(0.20, 0.25, 0.30), 0.04, 0.98)
	var rock_material := _make_material(Color(0.34, 0.37, 0.39), 0.0, 0.95)
	var snow_material := _make_material(Color(0.78, 0.86, 0.91), 0.0, 0.72)
	var pine_material := _make_material(Color(0.035, 0.18, 0.15), 0.0, 0.92)
	var ice_material := _make_material(Color(0.10, 0.52, 0.68), 0.25, 0.28)
	for side in [-1.0, 1.0]:
		for peak_index in range(18):
			var z := -float(peak_index) * 34.0 - 18.0
			var x: float = float(side) * (48.0 + float(peak_index % 4) * 8.0)
			var peak := _add_ellipsoid(race_environment_root, Vector3(34.0 + float(peak_index % 3) * 8.0, 30.0 + float(peak_index % 4) * 7.0, 42.0), Vector3(x, 8.0, z), cliff_material if peak_index % 2 == 0 else rock_material)
			peak.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var cap := _add_ellipsoid(race_environment_root, Vector3(17.0, 12.0, 22.0), Vector3(x - side * 3.0, 22.0 + float(peak_index % 3) * 3.0, z - 4.0), snow_material)
			cap.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for tree_index in range(30):
			var z := -float(tree_index) * 19.0 - 12.0
			var x: float = float(side) * (16.0 + float(tree_index % 5) * 5.0)
			var trunk := _add_box(race_environment_root, Vector3(0.45, 3.0, 0.45), Vector3(x, 1.25, z), cliff_material)
			trunk.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var crown := _add_ellipsoid(race_environment_root, Vector3(3.4, 6.2, 3.4), Vector3(x, 4.0, z), pine_material)
			crown.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Reflective icy markers and rock-cut retaining walls add mountain-road identity.
	for side in [-1.0, 1.0]:
		_add_box(race_environment_root, Vector3(1.2, 1.8, TRACK_LENGTH + 140.0), Vector3(side * 12.2, 0.35, -TRACK_LENGTH * 0.42), cliff_material)
		for marker_index in range(34):
			var z := -float(marker_index) * 17.0 - 5.0
			var marker := _add_box(race_environment_root, Vector3(0.18, 0.32, 1.3), Vector3(side * 11.45, 0.92, z), ice_material)
			marker.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Distant cyan route pylons make the elite course readable in fog.
	for pylon_index in range(10):
		var z := -float(pylon_index) * 55.0 - 25.0
		for side in [-1.0, 1.0]:
			var pylon := _add_box(race_environment_root, Vector3(0.26, 8.0, 0.26), Vector3(side * 17.0, 4.0, z), cliff_material)
			pylon.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var light := _add_box(race_environment_root, Vector3(0.58, 0.18, 0.58), Vector3(side * 17.0, 7.9, z), ice_material)
			light.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _build_player() -> void:
	car = CharacterBody3D.new()
	car.name = "PlayerCar"
	car.position = Vector3(0, 3.0 if vehicle_class == 3 else 0.42, 0)
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(1.9, 1.25, 4.0)
	collision.shape = shape
	collision.position.y = 0.52 # Lower collision mass center for a planted GT stance.
	car.add_child(collision)
	add_child(car)

	car_visual = Node3D.new()
	car_visual.name = "CarVisual"
	car.add_child(car_visual)
	var vehicle_model := Node3D.new()
	vehicle_model.name = "VehicleModel"
	car_visual.add_child(vehicle_model)
	if formula_one_mode:
		_add_formula_one_model(vehicle_model, CAR_PAINTS[selected_paint], true)
	else:
		_add_car_model(vehicle_model, Color(0.0, 0.72, 0.95), true)
	_apply_car_paint()
	_build_vehicle_effects()
	_build_damage_visuals()
	_build_impact_effect()
	_apply_selected_car_model()
	_build_player_robot()

	camera_rig = Node3D.new()
	camera_rig.position = Vector3(0, 3.7, 8.8)
	add_child(camera_rig)
	camera = Camera3D.new()
	camera.position = Vector3(0, 0.85, 4.0)
	camera.rotation_degrees.x = -13.0
	camera.fov = 76.0
	camera.current = true
	camera_rig.add_child(camera)

func _build_player_robot() -> void:
	var showcase := get_node_or_null("RobotShowcase")
	if showcase != null and showcase.has_method("_make_robot"):
		var detailed_robot = showcase.call("_make_robot", 0)
		if detailed_robot is Node3D:
			robot_visual = detailed_robot as Node3D
			robot_visual.name = "PlayerMechForm"
			robot_visual.scale = Vector3(0.76, 0.76, 0.76)
			robot_visual.position = Vector3(0.0, -0.12, 0.0)
			robot_visual.visible = false
			car.add_child(robot_visual)
			return
	robot_visual = Node3D.new()
	robot_visual.name = "PlayerMechForm"
	robot_visual.visible = false
	car.add_child(robot_visual)
	var armor := _make_material(Color(0.015, 0.34, 0.72), 0.82, 0.2)
	var dark := _make_material(Color(0.018, 0.028, 0.045), 0.78, 0.26)
	var cyan := _make_material(Color(0.0, 0.86, 1.0), 0.5, 0.16)
	cyan.emission_enabled = true
	cyan.emission = Color(0.0, 0.72, 1.0)
	cyan.emission_energy_multiplier = 1.8
	var joint := _make_material(Color(0.12, 0.18, 0.25), 0.68, 0.32)
	_add_box(robot_visual, Vector3(1.55, 1.65, 0.82), Vector3(0.0, 2.65, 0.0), armor)
	_add_box(robot_visual, Vector3(0.72, 0.68, 0.62), Vector3(0.0, 3.82, 0.0), dark)
	_add_box(robot_visual, Vector3(0.52, 0.13, 0.08), Vector3(0.0, 3.88, -0.33), cyan)
	_add_box(robot_visual, Vector3(0.82, 0.52, 0.58), Vector3(0.0, 1.72, 0.0), joint)
	_add_box(robot_visual, Vector3(0.56, 0.18, 0.12), Vector3(0.0, 2.82, -0.46), cyan)
	for side in [-1.0, 1.0]:
		_add_box(robot_visual, Vector3(0.78, 0.72, 0.82), Vector3(side * 1.12, 3.12, 0.0), armor)
		_add_box(robot_visual, Vector3(0.48, 0.92, 0.54), Vector3(side * 1.16, 2.35, 0.0), joint)
		_add_box(robot_visual, Vector3(0.62, 0.72, 0.68), Vector3(side * 1.16, 1.76, -0.12), armor)
		_add_box(robot_visual, Vector3(0.62, 0.18, 0.72), Vector3(side * 1.16, 2.03, -0.20), cyan)
		_add_box(robot_visual, Vector3(0.62, 0.92, 0.72), Vector3(side * 0.48, 0.88, 0.02), armor)
		_add_box(robot_visual, Vector3(0.78, 0.30, 1.02), Vector3(side * 0.48, 0.28, -0.12), dark)
		_add_box(robot_visual, Vector3(0.34, 1.08, 0.40), Vector3(side * 0.62, 4.02, 0.34), dark)
		_add_box(robot_visual, Vector3(0.20, 0.56, 0.10), Vector3(side * 0.62, 4.06, 0.56), cyan)

func _toggle_robot_form() -> void:
	if robot_visual == null or not is_instance_valid(robot_visual):
		return
	robot_mode = not robot_mode
	car_visual.visible = not robot_mode
	robot_visual.visible = robot_mode
	if transform_button != null:
		transform_button.text = "🏎 العودة إلى السيارة" if robot_mode else "🤖 التحول إلى روبوت"
		transform_button.add_theme_color_override("font_color", Color(0.0, 0.95, 1.0) if robot_mode else Color.WHITE)
	if status_label != null:
		status_label.text = "تم تفعيل وضع الروبوت" if robot_mode else "تمت العودة إلى وضع المركبة"
		status_label.add_theme_color_override("font_color", Color(0.0, 0.88, 1.0) if robot_mode else Color(0.25, 1.0, 0.62))

func _add_formula_one_model(parent: Node3D, body_color: Color, player_car: bool) -> void:
	# Original lightweight open-wheel single-seater silhouette for Formula racing.
	var paint := _make_material(body_color, 0.72, 0.2)
	var carbon := _make_material(Color(0.018, 0.025, 0.035), 0.62, 0.28)
	var glass := _make_material(Color(0.035, 0.075, 0.095), 0.35, 0.2)
	var accent := _make_material(Color(1.0, 0.78, 0.12) if player_car else body_color.lightened(0.32), 0.55, 0.22)
	# Narrow central monocoque, pointed nose and cockpit.
	_add_ellipsoid(parent, Vector3(0.72, 0.42, 2.55), Vector3(0.0, 0.62, -0.05), paint)
	_add_ellipsoid(parent, Vector3(0.48, 0.24, 1.15), Vector3(0.0, 0.70, -1.28), paint)
	_add_box(parent, Vector3(0.52, 0.12, 0.62), Vector3(0.0, 0.91, -1.42), accent)
	_add_ellipsoid(parent, Vector3(0.48, 0.48, 0.62), Vector3(0.0, 1.02, 0.05), glass)
	# Halo safety ring and support.
	_add_box(parent, Vector3(0.07, 0.55, 0.08), Vector3(0.0, 1.34, -0.22), carbon)
	_add_box(parent, Vector3(1.02, 0.07, 0.08), Vector3(0.0, 1.59, 0.04), carbon)
	# Sidepods and floor.
	_add_box(parent, Vector3(0.56, 0.34, 1.45), Vector3(-0.64, 0.48, 0.12), paint)
	_add_box(parent, Vector3(0.56, 0.34, 1.45), Vector3(0.64, 0.48, 0.12), paint)
	_add_box(parent, Vector3(1.62, 0.10, 2.62), Vector3(0.0, 0.28, 0.08), carbon)
	# Front wing with end plates.
	_add_box(parent, Vector3(2.18, 0.12, 0.38), Vector3(0.0, 0.37, -2.02), carbon)
	_add_box(parent, Vector3(1.82, 0.055, 0.13), Vector3(0.0, 0.47, -2.12), accent)
	for side in [-1.0, 1.0]:
		_add_box(parent, Vector3(0.10, 0.38, 0.40), Vector3(side * 1.04, 0.48, -2.02), paint)
		# Exposed wide slick tyres and metallic hubs.
		for axle_z in [-1.28, 1.22]:
			var tyre := MeshInstance3D.new()
			var tyre_mesh := CylinderMesh.new()
			tyre_mesh.top_radius = 0.48 if axle_z > 0.0 else 0.40
			tyre_mesh.bottom_radius = tyre_mesh.top_radius
			tyre_mesh.height = 0.34
			tyre.mesh = tyre_mesh
			tyre.material_override = _make_material(Color(0.012, 0.014, 0.018), 0.02, 0.92)
			tyre.rotation_degrees.z = 90.0
			tyre.position = Vector3(side * 1.03, 0.43, axle_z)
			parent.add_child(tyre)
			var rim := MeshInstance3D.new()
			var rim_mesh := CylinderMesh.new()
			rim_mesh.top_radius = 0.19
			rim_mesh.bottom_radius = 0.19
			rim_mesh.height = 0.36
			rim.mesh = rim_mesh
			rim.material_override = accent
			rim.rotation_degrees.z = 90.0
			rim.position = Vector3(side * 1.03, 0.43, axle_z)
			parent.add_child(rim)
	# Rear wing and central support.
	_add_box(parent, Vector3(2.05, 0.12, 0.34), Vector3(0.0, 1.30, 1.78), carbon)
	_add_box(parent, Vector3(1.78, 0.07, 0.16), Vector3(0.0, 1.43, 1.78), accent)
	_add_box(parent, Vector3(0.10, 0.48, 0.12), Vector3(0.0, 1.02, 1.63), carbon)
	# Racing number panel and front suspension wishbones.
	_add_box(parent, Vector3(0.08, 0.08, 0.72), Vector3(0.0, 0.93, 0.78), accent)
	for side in [-1.0, 1.0]:
		var wishbone := _add_box(parent, Vector3(0.045, 0.045, 1.22), Vector3(side * 0.72, 0.58, -0.82), carbon)
		wishbone.rotation.y = side * -0.20


func _get_motorcycle_lean(steering_input: float, current_speed: float) -> float:
	var speed_factor := clampf(current_speed / 80.0, 0.0, 1.0)
	var lean_limit := lerpf(0.16, 0.42, speed_factor)
	return clampf(-steering_input, -1.0, 1.0) * lean_limit

func _update_flight_altitude(delta: float) -> float:
	if vehicle_class != 3:
		return 0.0
	var pitch_input := 0.0
	if touch_climb or Input.is_key_pressed(KEY_R):
		pitch_input += 1.0
	if touch_descend or Input.is_key_pressed(KEY_F):
		pitch_input -= 1.0
	flight_altitude = clampf(flight_altitude + pitch_input * 5.0 * delta, 2.2, 9.0)
	return pitch_input

func _update_flight_controls() -> void:
	var show_flight_controls := vehicle_class == 3
	if climb_button != null:
		climb_button.visible = show_flight_controls
	if dive_button != null:
		dive_button.visible = show_flight_controls
	if not show_flight_controls:
		touch_climb = false
		touch_descend = false

func _toggle_race_mode() -> void:
	# Switching vehicle classes always returns from mech mode to the selected vehicle.
	if robot_mode:
		robot_mode = false
		if robot_visual != null and is_instance_valid(robot_visual):
			robot_visual.visible = false
		if car_visual != null:
			car_visual.visible = true
		if transform_button != null:
			transform_button.text = "🤖 التحول إلى روبوت"
	vehicle_class = (vehicle_class + 1) % 4
	formula_one_mode = vehicle_class == 1
	var class_names: Array[String] = ["🏎  سيارة GT", "🏁  فورمولا 1", "🏍  دراجة نارية", "✈  سباق الطائرات"]
	if race_mode_button != null:
		race_mode_button.text = class_names[vehicle_class] + "  •  اضغط للتبديل"
		race_mode_button.add_theme_color_override("font_color", Color(1.0, 0.86, 0.35) if formula_one_mode else Color(0.0, 0.88, 1.0))
	if hud_vehicle_button != null:
		hud_vehicle_button.text = class_names[vehicle_class] + "  •  تغيير الفئة"
		hud_vehicle_button.add_theme_color_override("font_color", Color(1.0, 0.86, 0.35) if formula_one_mode else Color(0.0, 0.88, 1.0))
	_rebuild_vehicle_models_for_mode()
	_update_flight_controls()
	if status_label != null:
		status_label.text = ["تم اختيار سيارة GT", "تم اختيار فورمولا 1", "تم اختيار دراجة نارية", "تم اختيار طائرة"][vehicle_class]


func _rebuild_vehicle_models_for_mode() -> void:
	if car_visual != null:
		var old_model := car_visual.get_node_or_null("VehicleModel")
		if old_model != null:
			car_visual.remove_child(old_model)
			old_model.free()
		wheel_assemblies.clear()
		var model := Node3D.new()
		model.name = "VehicleModel"
		car_visual.add_child(model)
		_match_vehicle_model(model, CAR_PAINTS[selected_paint], true)
		if vehicle_class == 0:
			_apply_selected_car_model()
		elif car_style_details != null and is_instance_valid(car_style_details):
			car_style_details.queue_free()
	if car != null:
		car.position.y = 3.0 if vehicle_class == 3 else 0.42
	for rival_index in range(rivals.size()):
		var rival := rivals[rival_index]
		var old_rival_model := rival.get_node_or_null("VehicleModel")
		if old_rival_model != null:
			rival.remove_child(old_rival_model)
			old_rival_model.free()
		var rival_model := Node3D.new()
		rival_model.name = "VehicleModel"
		rival.add_child(rival_model)
		var rival_color: Color = [Color(0.95, 0.27, 0.15), Color(0.98, 0.68, 0.12), Color(0.55, 0.34, 0.88), Color(0.82, 0.86, 0.91), Color(0.12, 0.72, 0.42)][rival_index % 5]
		_match_vehicle_model(rival_model, rival_color, false)


func _match_vehicle_model(parent: Node3D, paint: Color, player_vehicle: bool) -> void:
	match vehicle_class:
		0:
			_add_car_model(parent, paint, player_vehicle)
		1:
			_add_formula_one_model(parent, paint, player_vehicle)
		2:
			_add_motorcycle_model(parent, paint, player_vehicle)
		3:
			_add_aircraft_model(parent, paint, player_vehicle)


func _add_motorcycle_model(parent: Node3D, paint_color: Color, player_vehicle: bool) -> void:
	var paint := _make_material(paint_color, 0.72, 0.2)
	var carbon := _make_material(Color(0.018, 0.025, 0.035), 0.62, 0.28)
	var metal := _make_material(Color(0.48, 0.58, 0.66), 0.82, 0.24)
	var glow := _make_material(Color(0.0, 0.84, 1.0) if player_vehicle else paint_color.lightened(0.35), 0.55, 0.18)
	glow.emission_enabled = true
	glow.emission = glow.albedo_color
	glow.emission_energy_multiplier = 1.25
	# Two large exposed racing wheels, narrow frame, sculpted tank and tail.
	for z_pos in [-1.48, 1.42]:
		var tire := MeshInstance3D.new()
		var tire_mesh := CylinderMesh.new()
		tire_mesh.top_radius = 0.52
		tire_mesh.bottom_radius = 0.52
		tire_mesh.height = 0.22
		tire.mesh = tire_mesh
		tire.material_override = carbon
		tire.rotation_degrees.z = 90.0
		tire.position = Vector3(0.0, 0.54, z_pos)
		parent.add_child(tire)
		var rim := MeshInstance3D.new()
		var rim_mesh := CylinderMesh.new()
		rim_mesh.top_radius = 0.27
		rim_mesh.bottom_radius = 0.27
		rim_mesh.height = 0.24
		rim.mesh = rim_mesh
		rim.material_override = metal
		rim.rotation_degrees.z = 90.0
		rim.position = tire.position
		parent.add_child(rim)
	_add_ellipsoid(parent, Vector3(0.43, 0.48, 0.88), Vector3(0.0, 1.04, -0.05), paint)
	_add_ellipsoid(parent, Vector3(0.34, 0.25, 0.62), Vector3(0.0, 1.35, 0.62), paint)
	_add_ellipsoid(parent, Vector3(0.30, 0.24, 0.45), Vector3(0.0, 1.38, -0.72), carbon)
	_add_box(parent, Vector3(0.12, 0.52, 0.12), Vector3(0.0, 1.20, 0.78), metal)
	_add_box(parent, Vector3(1.12, 0.10, 0.12), Vector3(0.0, 1.42, -0.98), metal)
	_add_ellipsoid(parent, Vector3(0.34, 0.28, 0.34), Vector3(0.0, 1.55, -1.18), glow)
	_add_box(parent, Vector3(0.52, 0.12, 0.38), Vector3(0.0, 0.72, 0.88), carbon)
	_add_box(parent, Vector3(0.12, 0.42, 0.18), Vector3(0.0, 0.95, 0.0), metal)
	_add_box(parent, Vector3(0.12, 0.12, 0.68), Vector3(0.0, 0.74, -0.15), carbon)
	_add_box(parent, Vector3(0.12, 0.10, 0.72), Vector3(0.0, 0.76, 0.20), carbon)
	_add_ellipsoid(parent, Vector3(0.20, 0.30, 0.22), Vector3(0.0, 1.76, 0.12), carbon)
	_add_box(parent, Vector3(0.52, 0.06, 0.34), Vector3(0.0, 1.10, -0.54), glow)

	# MotoGP-inspired aerodynamic front fairing and dark racing windscreen.
	var front_fairing := _add_ellipsoid(parent, Vector3(0.62, 0.76, 0.86), Vector3(0.0, 1.27, -1.02), paint)
	front_fairing.name = "MotorcycleFrontFairing"
	front_fairing.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	var windscreen := _add_ellipsoid(parent, Vector3(0.40, 0.34, 0.42), Vector3(0.0, 1.70, -0.91), _make_material(Color(0.025, 0.11, 0.16), 0.38, 0.12))
	windscreen.name = "MotorcycleWindscreen"
	# Twin LED running lights and sharp lower carbon splitter.
	for side in [-1.0, 1.0]:
		var headlight := _add_ellipsoid(parent, Vector3(0.12, 0.10, 0.16), Vector3(side * 0.19, 1.13, -1.43), glow)
		headlight.name = "MotorcycleLED"
	var splitter := _add_box(parent, Vector3(0.78, 0.08, 0.30), Vector3(0.0, 0.88, -1.32), carbon)
	splitter.rotation.x = -0.12
	# Reinforced front fork legs and brake hardware.
	for side in [-1.0, 1.0]:
		var fork := _add_box(parent, Vector3(0.075, 0.78, 0.09), Vector3(side * 0.19, 0.91, -1.25), metal)
		fork.rotation.x = -0.10
		var brake_disc := MeshInstance3D.new()
		var disc_mesh := CylinderMesh.new()
		disc_mesh.top_radius = 0.31
		disc_mesh.bottom_radius = 0.31
		disc_mesh.height = 0.035
		brake_disc.mesh = disc_mesh
		brake_disc.material_override = metal
		brake_disc.rotation_degrees.z = 90.0
		brake_disc.position = Vector3(side * 0.14, 0.54, -1.48)
		parent.add_child(brake_disc)
	# Compact exhaust canister and rear-set foot pegs.
	var exhaust := _add_ellipsoid(parent, Vector3(0.20, 0.20, 0.82), Vector3(0.34, 0.91, 0.48), metal)
	exhaust.name = "MotorcycleExhaust"
	exhaust.rotation.x = -0.18
	for side in [-1.0, 1.0]:
		_add_box(parent, Vector3(0.24, 0.07, 0.16), Vector3(side * 0.30, 0.78, 0.24), carbon)
	# Original racing rider silhouette: tucked torso, helmet, arms and legs.
	var rider_suit := _make_material(Color(0.025, 0.045, 0.065), 0.18, 0.72)
	var rider := _add_ellipsoid(parent, Vector3(0.43, 0.62, 0.72), Vector3(0.0, 1.78, 0.18), rider_suit)
	rider.name = "MotorcycleRiderTorso"
	rider.rotation.x = -0.38
	var helmet := _add_ellipsoid(parent, Vector3(0.34, 0.34, 0.34), Vector3(0.0, 2.08, -0.38), paint)
	helmet.name = "MotorcycleRiderHelmet"
	var visor := _add_ellipsoid(parent, Vector3(0.29, 0.13, 0.20), Vector3(0.0, 2.09, -0.54), _make_material(Color(0.012, 0.055, 0.075), 0.55, 0.10))
	visor.name = "MotorcycleHelmetVisor"
	for side in [-1.0, 1.0]:
		var arm := _add_ellipsoid(parent, Vector3(0.16, 0.18, 0.72), Vector3(side * 0.27, 1.58, -0.43), rider_suit)
		arm.rotation.x = -0.42
		arm.rotation.z = side * 0.20
		var leg := _add_ellipsoid(parent, Vector3(0.19, 0.22, 0.72), Vector3(side * 0.20, 1.27, 0.49), rider_suit)
		leg.rotation.x = 0.30
	# Race number panel and contrasting side-wing accents.
	var number_panel := _add_box(parent, Vector3(0.035, 0.28, 0.40), Vector3(0.31, 1.22, -0.94), carbon)
	number_panel.name = "MotorcycleRaceNumberPanel"


func _add_aircraft_model(parent: Node3D, paint_color: Color, player_vehicle: bool) -> void:
	var paint := _make_material(paint_color, 0.68, 0.22)
	var dark := _make_material(Color(0.018, 0.028, 0.045), 0.72, 0.25)
	var glass := _make_material(Color(0.035, 0.12, 0.18), 0.5, 0.12)
	var glow := _make_material(Color(0.0, 0.84, 1.0) if player_vehicle else paint_color.lightened(0.35), 0.55, 0.18)
	glow.emission_enabled = true
	glow.emission = glow.albedo_color
	glow.emission_energy_multiplier = 1.5
	# Sleek single-seat jet racer with swept wings, tail fins and twin engines.
	_add_ellipsoid(parent, Vector3(0.48, 0.46, 3.25), Vector3(0.0, 1.32, -0.05), paint)
	_add_ellipsoid(parent, Vector3(0.38, 0.32, 1.02), Vector3(0.0, 1.56, -0.88), glass)
	_add_ellipsoid(parent, Vector3(0.30, 0.22, 1.20), Vector3(0.0, 1.20, 1.30), dark)
	_add_box(parent, Vector3(5.8, 0.16, 1.52), Vector3(0.0, 1.18, -0.05), paint)
	_add_box(parent, Vector3(3.6, 0.12, 0.78), Vector3(0.0, 1.35, 1.82), dark)
	_add_box(parent, Vector3(0.18, 0.82, 0.88), Vector3(0.0, 1.70, 2.00), paint)
	_add_box(parent, Vector3(0.24, 0.32, 0.42), Vector3(-0.32, 1.05, 2.72), glow)
	_add_box(parent, Vector3(0.24, 0.32, 0.42), Vector3(0.32, 1.05, 2.72), glow)
	for side in [-1.0, 1.0]:
		_add_ellipsoid(parent, Vector3(0.36, 0.34, 0.54), Vector3(side * 0.72, 1.12, 0.98), dark)
		_add_box(parent, Vector3(0.12, 0.12, 0.85), Vector3(side * 0.72, 0.92, 0.70), glow)
	# Retractable-style landing gear, kept light for mobile rendering.
	for side in [-1.0, 1.0]:
		_add_box(parent, Vector3(0.09, 0.42, 0.09), Vector3(side * 0.62, 0.62, 0.42), dark)
		var wheel := MeshInstance3D.new()
		var wheel_mesh := CylinderMesh.new()
		wheel_mesh.top_radius = 0.16
		wheel_mesh.bottom_radius = 0.16
		wheel_mesh.height = 0.12
		wheel.mesh = wheel_mesh
		wheel.material_override = dark
		wheel.rotation_degrees.z = 90.0
		wheel.position = Vector3(side * 0.62, 0.35, 0.42)
		parent.add_child(wheel)


func _add_car_model(parent: Node3D, body_color: Color, player_car: bool) -> void:
	# Use the licensed, textured GT glTF asset instead of constructing the car from boxes.
	var imported_scene := load("res://assets/jopan_gt_race_car.glb") as PackedScene
	if imported_scene != null:
		var imported_car := imported_scene.instantiate() as Node3D
		if imported_car != null:
			imported_car.name = "JOPAN_Realistic_GT"
			# The source model faces +Z; this game's racing direction is -Z.
			imported_car.rotation.y = PI
			imported_car.scale = Vector3.ONE
			# GLTFLoader-equivalent setup for Godot's native GLB importer:
			# preserve embedded PBR materials and enable shadows on every mesh.
			for node in imported_car.find_children("*", "MeshInstance3D", true, false):
				var mesh_instance := node as MeshInstance3D
				mesh_instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
				# Godot receives dynamic scene shadows by default; GLB PBR textures stay intact.
			parent.add_child(imported_car)
			var body_mesh := imported_car.find_child("Body", true, false) as MeshInstance3D
			if body_mesh != null and body_color != Color.WHITE:
				for surface_index in range(body_mesh.mesh.get_surface_count()):
					var source_material := body_mesh.get_active_material(surface_index) as StandardMaterial3D
					if source_material != null:
						var tinted_material := source_material.duplicate() as StandardMaterial3D
						tinted_material.albedo_color = body_color
						body_mesh.set_surface_override_material(surface_index, tinted_material)
			if player_car:
				# The model has separate front steering pivots and rear wheel nodes.
				for wheel_name in ["FrontLeftSteer", "FrontRightSteer", "RearLeftWheel", "RearRightWheel"]:
					var wheel_node := imported_car.find_child(wheel_name, true, false) as Node3D
					if wheel_node != null:
						wheel_assemblies.append(wheel_node)
				# Functional brake glow, placed at the rear of the imported body.
				var brake_material := _make_material(Color(0.42, 0.012, 0.018), 0.18, 0.22)
				brake_material.emission_enabled = true
				brake_material.emission = Color(1.0, 0.015, 0.025)
				brake_material.emission_energy_multiplier = 0.65
				for side in [-1.0, 1.0]:
					var brake_light := _add_box(imported_car, Vector3(0.42, 0.075, 0.035), Vector3(side * 0.55, 0.57, 1.62), brake_material)
					brake_lights.append(brake_light)
			return
	# Fallback remains available if the downloadable asset is unavailable.
	_add_procedural_car_model(parent, body_color, player_car)


func _add_procedural_car_model(parent: Node3D, body_color: Color, player_car: bool) -> void:
	# Fallback procedural body; normal builds use the textured GLB above.
	var body_mat := _make_material(body_color, 0.78, 0.19)
	var dark_mat := _make_material(Color(0.012, 0.022, 0.032), 0.48, 0.28)
	var carbon_mat := _make_material(Color(0.025, 0.035, 0.045), 0.62, 0.3)
	var trim_mat := _make_material(Color(0.0, 0.78, 1.0) if player_car else body_color.lightened(0.22), 0.5, 0.2)
	var glass_mat := _make_material(Color(0.012, 0.055, 0.082), 0.62, 0.1)
	# Smooth ellipsoid hull replaces the old box-like center shell.
	var body := _add_ellipsoid(parent, Vector3(2.02, 0.66, 4.28), Vector3(0, 0.69, 0), body_mat)
	body.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	# Tapered bonnet and rear deck blend into the main shell.
	_add_ellipsoid(parent, Vector3(1.78, 0.25, 1.48), Vector3(0, 0.87, -1.38), body_mat)
	_add_ellipsoid(parent, Vector3(1.72, 0.24, 0.92), Vector3(0, 0.84, 1.42), body_mat)
	# Rounded wheel arches visually connect the body to each tire.
	for side in [-1.0, 1.0]:
		_add_ellipsoid(parent, Vector3(0.48, 0.46, 0.92), Vector3(side * 0.86, 0.68, -1.34), body_mat)
		_add_ellipsoid(parent, Vector3(0.48, 0.46, 0.92), Vector3(side * 0.86, 0.68, 1.34), body_mat)
	# Long low bonnet and front splitter.
	_add_box(parent, Vector3(1.92, 0.10, 0.48), Vector3(0, 0.48, -2.02), carbon_mat)
	_add_box(parent, Vector3(1.54, 0.07, 0.22), Vector3(0, 0.43, -2.22), trim_mat)
	# Wide rear shoulders and side skirts make the silhouette feel planted.
	for side in [-1.0, 1.0]:
		var shoulder := _add_box(parent, Vector3(0.28, 0.34, 2.85), Vector3(side * 0.86, 0.72, 0.28), body_mat)
		shoulder.rotation.z = side * -0.035
		_add_box(parent, Vector3(0.13, 0.16, 2.55), Vector3(side * 0.99, 0.43, 0.12), carbon_mat)
		_add_box(parent, Vector3(0.045, 0.055, 1.35), Vector3(side * 1.055, 0.53, -0.05), trim_mat)
		_add_box(parent, Vector3(0.18, 0.12, 0.48), Vector3(side * 0.91, 0.88, -1.55), body_mat)
	# Low racing canopy, panoramic windscreen and rear glass.
	var cabin := _add_box(parent, Vector3(1.43, 0.62, 1.88), Vector3(0, 1.22, -0.12), glass_mat)
	cabin.rotation.x = -0.035
	cabin.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	_add_box(parent, Vector3(1.48, 0.12, 0.48), Vector3(0, 1.50, -0.77), body_mat)
	_add_box(parent, Vector3(1.48, 0.11, 0.42), Vector3(0, 1.48, 0.63), body_mat)
	_add_box(parent, Vector3(1.52, 0.09, 0.12), Vector3(0, 1.53, -0.22), carbon_mat)
	# Angled A-pillars and side glazing break up the blocky canopy silhouette.
	for side in [-1.0, 1.0]:
		var front_pillar := _add_box(parent, Vector3(0.075, 0.48, 0.10), Vector3(side * 0.67, 1.34, -0.64), body_mat)
		front_pillar.rotation.x = -0.52
		front_pillar.rotation.z = side * -0.10
		var rear_pillar := _add_box(parent, Vector3(0.075, 0.42, 0.10), Vector3(side * 0.67, 1.31, 0.55), body_mat)
		rear_pillar.rotation.x = 0.48
		rear_pillar.rotation.z = side * -0.10
		var side_glass := _add_box(parent, Vector3(0.045, 0.34, 0.78), Vector3(side * 0.728, 1.31, -0.02), glass_mat)
		side_glass.rotation.z = side * -0.05
	# Hood vents, front air intakes and rear diffuser.
	for side in [-1.0, 1.0]:
		_add_box(parent, Vector3(0.34, 0.035, 0.48), Vector3(side * 0.55, 1.025, -1.35), carbon_mat)
		_add_box(parent, Vector3(0.48, 0.18, 0.07), Vector3(side * 0.58, 0.62, -2.12), dark_mat)
		_add_box(parent, Vector3(0.07, 0.055, 0.36), Vector3(side * 0.73, 0.69, -2.17), trim_mat)
	_add_box(parent, Vector3(1.46, 0.13, 0.12), Vector3(0, 0.52, 2.12), carbon_mat)
	for x in [-0.48, -0.16, 0.16, 0.48]:
		_add_box(parent, Vector3(0.055, 0.18, 0.38), Vector3(x, 0.43, 2.02), carbon_mat)
	# Sculpted front corner aero, hood center blade and deep side air intakes.
	_add_box(parent, Vector3(0.12, 0.08, 1.18), Vector3(0, 1.035, -1.40), trim_mat)
	for side in [-1.0, 1.0]:
		var front_canard := _add_box(parent, Vector3(0.52, 0.075, 0.28), Vector3(side * 0.78, 0.52, -1.88), carbon_mat)
		front_canard.rotation.y = side * -0.18
		var side_intake := _add_box(parent, Vector3(0.055, 0.24, 0.62), Vector3(side * 1.055, 0.78, 0.78), dark_mat)
		side_intake.rotation.x = -0.10
		_add_box(parent, Vector3(0.08, 0.055, 0.48), Vector3(side * 1.08, 0.66, 0.78), trim_mat)
	# Four performance wheels with metallic rims, hubs and visible spokes.
	for x in [-0.99, 0.99]:
		for z in [-1.34, 1.38]:
			var wheel_mount := Node3D.new()
			wheel_mount.name = "WheelAssembly"
			wheel_mount.position = Vector3(x, 0.42, z)
			parent.add_child(wheel_mount)
			wheel_assemblies.append(wheel_mount)
			var wheel := MeshInstance3D.new()
			var wheel_mesh := CylinderMesh.new()
			wheel_mesh.top_radius = 0.43
			wheel_mesh.bottom_radius = 0.43
			wheel_mesh.height = 0.34
			wheel.mesh = wheel_mesh
			wheel.material_override = mat_wheel
			wheel.rotation_degrees.z = 90.0
			wheel_mount.add_child(wheel)
			var rim := MeshInstance3D.new()
			var rim_mesh := CylinderMesh.new()
			rim_mesh.top_radius = 0.285
			rim_mesh.bottom_radius = 0.285
			rim_mesh.height = 0.355
			rim.mesh = rim_mesh
			rim.material_override = _make_material(Color(0.48, 0.57, 0.65), 0.88, 0.18)
			rim.rotation_degrees.z = 90.0
			rim.position = Vector3(signf(x) * 0.012, 0.0, 0.0)
			wheel_mount.add_child(rim)
			var hub := MeshInstance3D.new()
			var hub_mesh := CylinderMesh.new()
			hub_mesh.top_radius = 0.095
			hub_mesh.bottom_radius = 0.095
			hub_mesh.height = 0.38
			hub.mesh = hub_mesh
			hub.material_override = trim_mat
			hub.rotation_degrees.z = 90.0
			hub.position = Vector3(signf(x) * 0.025, 0.0, 0.0)
			wheel_mount.add_child(hub)
			for spoke_index in range(5):
				var spoke := _add_box(wheel_mount, Vector3(0.035, 0.31, 0.055), Vector3(signf(x) * 0.205, 0.0, 0.0), carbon_mat)
				spoke.rotation.x = float(spoke_index) * TAU / 5.0
	# Mirrors and a dramatic rear wing.
	for side in [-1.0, 1.0]:
		_add_box(parent, Vector3(0.25, 0.11, 0.20), Vector3(side * 0.83, 1.18, -0.78), body_mat)
		_add_box(parent, Vector3(0.07, 0.06, 0.12), Vector3(side * 1.03, 1.18, -0.78), dark_mat)
	if player_car:
		for side in [-1.0, 1.0]:
			_add_box(parent, Vector3(0.09, 0.40, 0.10), Vector3(side * 0.68, 1.27, 1.62), carbon_mat)
		_add_box(parent, Vector3(1.92, 0.12, 0.34), Vector3(0, 1.49, 1.72), carbon_mat)
		_add_box(parent, Vector3(1.78, 0.055, 0.10), Vector3(0, 1.57, 1.72), trim_mat)
		# Wing endplates, twin exhaust outlets and a more aggressive rear deck.
		for side in [-1.0, 1.0]:
			_add_box(parent, Vector3(0.075, 0.30, 0.34), Vector3(side * 0.91, 1.48, 1.72), carbon_mat)
			_add_box(parent, Vector3(0.28, 0.10, 0.10), Vector3(side * 0.48, 0.70, 2.19), dark_mat)
			_add_box(parent, Vector3(0.18, 0.045, 0.045), Vector3(side * 0.48, 0.70, 2.245), trim_mat)
		_add_box(parent, Vector3(0.62, 0.055, 0.12), Vector3(0, 0.96, 1.15), body_mat)
		for x in [-0.62, 0.62]:
			var headlight_mat := _make_material(Color(0.65, 0.9, 1.0), 0.1, 0.12)
			headlight_mat.emission_enabled = true
			headlight_mat.emission = Color(0.18, 0.72, 1.0)
			headlight_mat.emission_energy_multiplier = 1.8
			_add_box(parent, Vector3(0.48, 0.085, 0.07), Vector3(x, 0.83, -2.12), headlight_mat)
		var rear_light_material := _make_material(Color(0.28, 0.015, 0.02), 0.1, 0.2)
		rear_light_material.emission_enabled = true
		rear_light_material.emission = Color(1.0, 0.012, 0.025)
		rear_light_material.emission_energy_multiplier = 0.8
		for x in [-0.70, 0.0, 0.70]:
			var rear_light := _add_box(parent, Vector3(0.38, 0.10, 0.075), Vector3(x, 0.77, 2.14), rear_light_material)
			brake_lights.append(rear_light)
		var underglow_material := _make_material(Color(0.0, 0.55, 0.78), 0.15, 0.3)
		underglow_material.emission_enabled = true
		underglow_material.emission = Color(0.0, 0.48, 0.9)
		underglow_material.emission_energy_multiplier = 1.15
		_add_box(parent, Vector3(1.48, 0.035, 2.65), Vector3(0, 0.34, 0.0), underglow_material)
		# Precision GT detailing: layered hood vents, side gills, brake hardware and rear diffuser.
		for side in [-1.0, 1.0]:
			for vent_index in range(4):
				var vent := _add_box(parent, Vector3(0.035, 0.025, 0.34), Vector3(side * (0.48 + float(vent_index) * 0.055), 1.035, -1.34 + float(vent_index) * 0.09), carbon_mat)
				vent.rotation.y = side * -0.12
			for gill_index in range(3):
				var gill := _add_box(parent, Vector3(0.035, 0.045, 0.28), Vector3(side * 1.075, 0.83, 0.55 + float(gill_index) * 0.18), trim_mat)
				gill.rotation.x = -0.12
			var brake_disc := MeshInstance3D.new()
			var disc_mesh := CylinderMesh.new()
			disc_mesh.top_radius = 0.25
			disc_mesh.bottom_radius = 0.25
			disc_mesh.height = 0.035
			brake_disc.mesh = disc_mesh
			brake_disc.material_override = _make_material(Color(0.34, 0.39, 0.44), 0.88, 0.3)
			brake_disc.rotation_degrees.z = 90.0
			brake_disc.position = Vector3(side * 1.17, 0.42, -1.34)
			parent.add_child(brake_disc)
		_add_box(parent, Vector3(0.12, 0.12, 0.58), Vector3(0.0, 0.55, 2.22), carbon_mat)
		_add_box(parent, Vector3(0.08, 0.08, 0.34), Vector3(-0.18, 0.94, -1.78), trim_mat)
		_add_box(parent, Vector3(0.08, 0.08, 0.34), Vector3(0.18, 0.94, -1.78), trim_mat)

func _set_brake_lights(active: bool) -> void:
	for light in brake_lights:
		if light == null:
			continue
		var material := light.material_override as StandardMaterial3D
		if material != null:
			material.emission_energy_multiplier = 2.8 if active else 0.7

func _build_vehicle_effects() -> void:
	# Lightweight GPU particles: short-lived exhaust boost and tire smoke.
	var nitro_material := ParticleProcessMaterial.new()
	nitro_material.direction = Vector3(0.0, 0.12, 1.0)
	nitro_material.spread = 13.0
	nitro_material.initial_velocity_min = 5.0
	nitro_material.initial_velocity_max = 9.0
	nitro_material.gravity = Vector3(0.0, 0.4, 0.0)
	nitro_material.scale_min = 0.12
	nitro_material.scale_max = 0.28
	nitro_material.color = Color(0.12, 0.78, 1.0, 0.9)
	nitro_particles = GPUParticles3D.new()
	nitro_particles.name = "NitroExhaust"
	nitro_particles.position = Vector3(0.0, 0.55, 2.05)
	nitro_particles.amount = 36
	nitro_particles.lifetime = 0.42
	nitro_particles.explosiveness = 0.0
	nitro_particles.emitting = false
	nitro_particles.process_material = nitro_material
	var nitro_sphere := SphereMesh.new()
	nitro_sphere.radius = 0.16
	nitro_sphere.height = 0.32
	nitro_particles.draw_pass_1 = nitro_sphere
	car_visual.add_child(nitro_particles)

	var smoke_material := ParticleProcessMaterial.new()
	smoke_material.direction = Vector3(0.0, 1.0, 0.0)
	smoke_material.spread = 38.0
	smoke_material.initial_velocity_min = 0.7
	smoke_material.initial_velocity_max = 2.2
	smoke_material.gravity = Vector3(0.0, 0.65, 0.0)
	smoke_material.scale_min = 0.22
	smoke_material.scale_max = 0.48
	smoke_material.color = Color(0.68, 0.72, 0.76, 0.42)
	drift_particles = GPUParticles3D.new()
	drift_particles.name = "DriftTireSmoke"
	drift_particles.position = Vector3(0.0, 0.38, 1.45)
	drift_particles.amount = 44
	drift_particles.lifetime = 0.85
	drift_particles.explosiveness = 0.0
	drift_particles.emitting = false
	drift_particles.process_material = smoke_material
	var smoke_sphere := SphereMesh.new()
	smoke_sphere.radius = 0.2
	smoke_sphere.height = 0.4
	drift_particles.draw_pass_1 = smoke_sphere
	car_visual.add_child(drift_particles)

func _build_damage_visuals() -> void:
	# Lightweight surface scars are hidden until the player car takes collision damage.
	var scar_material := _make_material(Color(0.018, 0.028, 0.038), 0.22, 0.62)
	var bright_scar_material := _make_material(Color(0.22, 0.31, 0.36), 0.58, 0.32)
	var scar_specs: Array[Dictionary] = [
		{"size": Vector3(0.035, 0.018, 0.42), "position": Vector3(-0.48, 1.018, -1.48), "rotation": 0.24},
		{"size": Vector3(0.028, 0.016, 0.31), "position": Vector3(-0.20, 1.02, -1.66), "rotation": -0.36},
		{"size": Vector3(0.032, 0.018, 0.38), "position": Vector3(0.43, 1.018, -1.40), "rotation": -0.28},
		{"size": Vector3(0.025, 0.016, 0.30), "position": Vector3(0.72, 0.82, -0.28), "rotation": 0.18},
		{"size": Vector3(0.025, 0.016, 0.34), "position": Vector3(-0.72, 0.82, 0.35), "rotation": -0.20},
		{"size": Vector3(0.035, 0.018, 0.44), "position": Vector3(0.35, 0.82, 1.72), "rotation": 0.32}
	]
	for index in range(scar_specs.size()):
		var spec: Dictionary = scar_specs[index]
		var scar := _add_box(car_visual, spec["size"], spec["position"], scar_material if index % 2 == 0 else bright_scar_material)
		scar.rotation.y = float(spec["rotation"])
		scar.name = "CollisionScar_%02d" % index
		scar.visible = false
		scar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		damage_marks.append(scar)


func _update_damage_visuals() -> void:
	var visible_marks := 0
	if car_damage >= 18.0:
		visible_marks = 2
	if car_damage >= 36.0:
		visible_marks = 4
	if car_damage >= 54.0:
		visible_marks = 6
	for index in range(damage_marks.size()):
		damage_marks[index].visible = index < visible_marks


func _build_impact_effect() -> void:
	var spark_material := ParticleProcessMaterial.new()
	spark_material.direction = Vector3(0.0, 0.7, 1.0)
	spark_material.spread = 72.0
	spark_material.initial_velocity_min = 4.0
	spark_material.initial_velocity_max = 10.0
	spark_material.gravity = Vector3(0.0, -9.0, 0.0)
	spark_material.scale_min = 0.045
	spark_material.scale_max = 0.11
	spark_material.color = Color(1.0, 0.62, 0.18, 1.0)
	impact_particles = GPUParticles3D.new()
	impact_particles.name = "ImpactSparks"
	impact_particles.amount = 28
	impact_particles.lifetime = 0.38
	impact_particles.one_shot = true
	impact_particles.explosiveness = 0.92
	impact_particles.emitting = false
	impact_particles.process_material = spark_material
	var spark_mesh := SphereMesh.new()
	spark_mesh.radius = 0.055
	spark_mesh.height = 0.11
	impact_particles.draw_pass_1 = spark_mesh
	add_child(impact_particles)

func _build_opponents() -> void:
	var colors: Array[Color] = [Color(0.95, 0.27, 0.15), Color(0.98, 0.68, 0.12), Color(0.55, 0.34, 0.88), Color(0.82, 0.86, 0.91), Color(0.12, 0.72, 0.42)]
	for i in range(7):
		var rival := Node3D.new()
		rival.name = "Rival_%02d" % (i + 1)
		rival.position = Vector3([-5.8, 5.8, -1.9, 2.0, -5.8, 5.8, 0.0][i], 0.0, -float(i + 1) * 66.0)
		add_child(rival)
		var rival_model := Node3D.new()
		rival_model.name = "VehicleModel"
		rival.add_child(rival_model)
		if formula_one_mode:
			_add_formula_one_model(rival_model, colors[i % colors.size()], false)
		else:
			_add_car_model(rival_model, colors[i % colors.size()], false)
		rivals.append(rival)
		var speed_range: Vector2 = RACE_EVENT_RIVAL_SPEEDS[selected_race_event]
		rival_speeds.append(rng.randf_range(speed_range.x, speed_range.y))
		rival_lane_targets.append(rival.position.x)
		rival_decision_timers.append(rng.randf_range(0.8, 2.0))

func _build_finish_gate() -> void:
	var finish_z := -TRACK_LENGTH
	for x in [-8.0, 8.0]:
		_add_box(self, Vector3(0.7, 8.0, 0.7), Vector3(x, 4.0, finish_z), _make_material(Color(0.95, 0.72, 0.22), 0.35))
	_add_box(self, Vector3(16.7, 0.75, 0.7), Vector3(0, 8.0, finish_z), _make_material(Color(0.02, 0.12, 0.18), 0.25))
	for i in range(16):
		var tile_color := Color.WHITE if i % 2 == 0 else Color(0.03, 0.04, 0.06)
		_add_box(self, Vector3(1.0, 0.78, 0.08), Vector3(-7.5 + float(i) * 1.0, 8.0, finish_z - 0.38), _make_material(tile_color))

func _build_checkpoints() -> void:
	var checkpoint_material := _make_material(Color(0.0, 0.72, 0.95), 0.25, 0.3)
	for checkpoint_distance in [140.0, 280.0, 420.0]:
		var checkpoint_z: float = -float(checkpoint_distance)
		for side_x in [-8.0, 8.0]:
			_add_box(self, Vector3(0.35, 4.8, 0.35), Vector3(side_x, 2.4, checkpoint_z), checkpoint_material)
		_add_box(self, Vector3(16.0, 0.28, 0.35), Vector3(0, 4.8, checkpoint_z), checkpoint_material)

func _build_start_lights() -> void:
	# Overhead start gantry with three individually controlled signal lamps.
	var frame_material := _make_material(Color(0.025, 0.045, 0.065), 0.72, 0.28)
	_add_box(self, Vector3(0.42, 6.4, 0.42), Vector3(-9.0, 3.2, -10.0), frame_material)
	_add_box(self, Vector3(0.42, 6.4, 0.42), Vector3(9.0, 3.2, -10.0), frame_material)
	_add_box(self, Vector3(18.4, 0.48, 0.55), Vector3(0.0, 6.25, -10.0), frame_material)
	for lamp_index in range(3):
		var lamp := MeshInstance3D.new()
		var lamp_mesh := SphereMesh.new()
		lamp_mesh.radius = 0.34
		lamp_mesh.height = 0.68
		lamp_mesh.radial_segments = 12
		lamp_mesh.rings = 6
		lamp.mesh = lamp_mesh
		lamp.position = Vector3(float(lamp_index - 1) * 1.35, 6.25, -9.62)
		lamp.material_override = _make_material(Color(0.16, 0.025, 0.02), 0.1, 0.3)
		add_child(lamp)
		start_lamps.append(lamp)

func _update_start_lights() -> void:
	for lamp_index in range(start_lamps.size()):
		var lamp_material := start_lamps[lamp_index].material_override as StandardMaterial3D
		if lamp_material == null:
			continue
		var lamp_active := race_started or (3.0 - countdown_remaining) >= float(lamp_index) * 0.85
		var lamp_color := Color(0.12, 1.0, 0.32) if race_started else (Color(1.0, 0.045, 0.018) if lamp_active else Color(0.16, 0.025, 0.02))
		lamp_material.albedo_color = lamp_color
		lamp_material.emission_enabled = lamp_active
		lamp_material.emission = lamp_color
		lamp_material.emission_energy_multiplier = 1.6 if lamp_active else 0.0

func _build_hud() -> void:
	var layer := CanvasLayer.new()
	layer.name = "JopanRaceHUD"
	layer.layer = 25
	add_child(layer)
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(root)

	var title := _make_label("جوبان  /  سباق", 24, Color(0.88, 0.96, 1.0))
	title.position = Vector2(28, 22)
	title.size = Vector2(300, 38)
	root.add_child(title)

	speed_label = _make_label("000", 48, Color(0.0, 0.82, 1.0))
	speed_label.position = Vector2(28, 68)
	speed_label.size = Vector2(180, 58)
	root.add_child(speed_label)
	var unit := _make_label("كم/س", 14, Color(0.76, 0.84, 0.91))
	unit.position = Vector2(34, 120)
	root.add_child(unit)

	distance_label = _make_label("المسافة  000 / 560 م", 16, Color(0.9, 0.94, 0.98))
	distance_label.position = Vector2(28, 154)
	distance_label.size = Vector2(280, 28)
	root.add_child(distance_label)

	checkpoint_label = _make_label("نقطة تفتيش  0 / 3", 14, Color(0.0, 0.82, 1.0))
	checkpoint_label.position = Vector2(28, 184)
	checkpoint_label.size = Vector2(230, 24)
	root.add_child(checkpoint_label)

	rank_label = _make_label("المركز  08 / 08", 14, Color(1.0, 0.82, 0.38))
	rank_label.position = Vector2(28, 210)
	rank_label.size = Vector2(230, 24)
	root.add_child(rank_label)

	status_label = _make_label("استعد  •  اضغط للتسارع", 18, Color(1.0, 0.72, 0.25))
	status_label.position = Vector2(0, 28)
	status_label.size = Vector2(420, 32)
	status_label.anchor_left = 0.5
	status_label.anchor_right = 0.5
	status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root.add_child(status_label)

	nitro_bar = ProgressBar.new()
	nitro_bar.position = Vector2(28, 242)
	nitro_bar.size = Vector2(210, 13)
	nitro_bar.min_value = 0
	nitro_bar.max_value = 100
	nitro_bar.value = nitro
	nitro_bar.show_percentage = false
	root.add_child(nitro_bar)

	transform_button = Button.new()
	transform_button.text = "🤖 تحوّل"
	transform_button.position = Vector2(-126, -344)
	transform_button.size = Vector2(252, 56)
	transform_button.anchor_left = 0.5
	transform_button.anchor_right = 0.5
	transform_button.anchor_top = 1.0
	transform_button.anchor_bottom = 1.0
	_style_hud_action_button(transform_button, true)
	root.add_child(transform_button)
	transform_button.pressed.connect(_toggle_robot_form)

	hud_vehicle_button = Button.new()
	hud_vehicle_button.text = "🏎  سيارة GT  •  تغيير الفئة"
	hud_vehicle_button.position = Vector2(-126, -280)
	hud_vehicle_button.size = Vector2(252, 50)
	hud_vehicle_button.anchor_left = 0.5
	hud_vehicle_button.anchor_right = 0.5
	hud_vehicle_button.anchor_top = 1.0
	hud_vehicle_button.anchor_bottom = 1.0
	_style_hud_action_button(hud_vehicle_button, false)
	root.add_child(hud_vehicle_button)
	hud_vehicle_button.pressed.connect(_toggle_race_mode)

	_add_touch_button(root, "◀", Vector2(24, -112), Vector2(96, 88), "left")
	_add_touch_button(root, "▶", Vector2(132, -112), Vector2(96, 88), "right")
	_add_touch_button(root, "فرامل", Vector2(-222, -112), Vector2(92, 88), "brake")
	_add_touch_button(root, "انطلق", Vector2(-116, -112), Vector2(92, 88), "accel")
	_add_touch_button(root, "نيترو", Vector2(-116, -218), Vector2(92, 76), "nitro")
	_add_touch_button(root, "انجراف", Vector2(-222, -218), Vector2(92, 76), "drift")
	climb_button = Button.new()
	climb_button.text = "ارتفاع  +"
	climb_button.position = Vector2(-330, -218)
	climb_button.size = Vector2(96, 76)
	climb_button.anchor_left = 1.0
	climb_button.anchor_right = 1.0
	climb_button.anchor_top = 1.0
	climb_button.anchor_bottom = 1.0
	climb_button.focus_mode = Control.FOCUS_NONE
	climb_button.add_theme_font_size_override("font_size", 13)
	root.add_child(climb_button)
	climb_button.button_down.connect(_set_touch_action.bind("climb", true))
	climb_button.button_up.connect(_set_touch_action.bind("climb", false))
	dive_button = Button.new()
	dive_button.text = "هبوط  -"
	dive_button.position = Vector2(-330, -130)
	dive_button.size = Vector2(96, 76)
	dive_button.anchor_left = 1.0
	dive_button.anchor_right = 1.0
	dive_button.anchor_top = 1.0
	dive_button.anchor_bottom = 1.0
	dive_button.focus_mode = Control.FOCUS_NONE
	dive_button.add_theme_font_size_override("font_size", 13)
	root.add_child(dive_button)
	dive_button.button_down.connect(_set_touch_action.bind("descend", true))
	dive_button.button_up.connect(_set_touch_action.bind("descend", false))
	_update_flight_controls()

	var restart_button := Button.new()
	restart_button.text = "إعادة السباق"
	restart_button.position = Vector2(-154, 22)
	restart_button.size = Vector2(126, 42)
	restart_button.anchor_left = 1.0
	restart_button.anchor_right = 1.0
	restart_button.add_theme_font_size_override("font_size", 14)
	restart_button.focus_mode = Control.FOCUS_NONE
	root.add_child(restart_button)
	restart_button.pressed.connect(_restart_race)

	pause_button = Button.new()
	pause_button.text = "إيقاف مؤقت"
	pause_button.position = Vector2(-286, 22)
	pause_button.size = Vector2(118, 42)
	pause_button.anchor_left = 1.0
	pause_button.anchor_right = 1.0
	pause_button.add_theme_font_size_override("font_size", 14)
	pause_button.focus_mode = Control.FOCUS_NONE
	root.add_child(pause_button)
	pause_button.pressed.connect(_toggle_pause)

	var hint := _make_label("الأسهم للتوجيه  •  المسافة للنيترو", 12, Color(0.72, 0.8, 0.88))
	hint.position = Vector2(28, -34)
	hint.anchor_top = 1.0
	hint.anchor_bottom = 1.0
	hint.size = Vector2(340, 22)
	root.add_child(hint)
	_build_pause_overlay(root)

func _style_hud_action_button(button: Button, primary: bool) -> void:
	button.add_theme_font_size_override("font_size", 16 if primary else 14)
	button.add_theme_color_override("font_color", Color.WHITE)
	button.add_theme_color_override("font_hover_color", Color.WHITE)
	button.add_theme_color_override("font_pressed_color", Color.WHITE)
	button.focus_mode = Control.FOCUS_NONE
	button.mouse_filter = Control.MOUSE_FILTER_STOP
	button.z_index = 12
	button.custom_minimum_size = Vector2(252.0, 50.0)
	var normal := StyleBoxFlat.new()
	normal.bg_color = Color(0.72, 0.015, 0.055, 0.98) if primary else Color(0.008, 0.12, 0.20, 0.98)
	normal.border_color = Color(1.0, 0.28, 0.30, 1.0) if primary else Color(0.0, 0.78, 1.0, 1.0)
	normal.set_border_width_all(2)
	normal.set_corner_radius_all(15)
	normal.content_margin_left = 12.0
	normal.content_margin_right = 12.0
	normal.shadow_color = Color(0.0, 0.0, 0.0, 0.55)
	normal.shadow_size = 8
	button.add_theme_stylebox_override("normal", normal)
	var hover := normal.duplicate() as StyleBoxFlat
	hover.bg_color = Color(0.94, 0.025, 0.075, 1.0) if primary else Color(0.015, 0.22, 0.34, 1.0)
	button.add_theme_stylebox_override("hover", hover)
	button.add_theme_stylebox_override("pressed", hover)

func _build_pause_overlay(root: Control) -> void:
	pause_overlay = Control.new()
	pause_overlay.name = "PauseOverlay"
	pause_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	pause_overlay.visible = false
	pause_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	root.add_child(pause_overlay)

	var shade := ColorRect.new()
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.color = Color(0.005, 0.012, 0.035, 0.78)
	shade.mouse_filter = Control.MOUSE_FILTER_STOP
	pause_overlay.add_child(shade)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.offset_left = 18.0
	center.offset_right = -18.0
	center.offset_top = 12.0
	center.offset_bottom = -12.0
	pause_overlay.add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(420.0, 430.0)
	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = Color(0.012, 0.045, 0.12, 0.97)
	panel_style.border_color = Color(0.0, 0.72, 1.0, 0.95)
	panel_style.set_border_width_all(3)
	panel_style.set_corner_radius_all(22)
	panel_style.shadow_color = Color(0.0, 0.48, 1.0, 0.35)
	panel_style.shadow_size = 22
	panel_style.content_margin_left = 28.0
	panel_style.content_margin_right = 28.0
	panel_style.content_margin_top = 25.0
	panel_style.content_margin_bottom = 25.0
	panel.add_theme_stylebox_override("panel", panel_style)
	center.add_child(panel)

	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 17)
	panel.add_child(content)

	var heading := _make_label("Ⅱ   اللعبة متوقفة", 30, Color(0.92, 0.98, 1.0))
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	heading.custom_minimum_size.y = 48.0
	content.add_child(heading)

	var accent := ColorRect.new()
	accent.custom_minimum_size = Vector2(0.0, 3.0)
	accent.color = Color(0.0, 0.78, 1.0)
	content.add_child(accent)

	var subtitle := _make_label("تم إيقاف السباق مؤقتاً", 14, Color(0.53, 0.83, 1.0))
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	content.add_child(subtitle)

	var resume := _make_pause_button("▶   متابعة", Color(0.02, 0.88, 0.30), Color(0.005, 0.12, 0.055))
	content.add_child(resume)
	resume.pressed.connect(_resume_race)

	var replay := _make_pause_button("↻   إعادة السباق", Color(0.0, 0.62, 1.0), Color(0.012, 0.075, 0.18))
	content.add_child(replay)
	replay.pressed.connect(_replay_race)

	var home := _make_pause_button("⌂   الرئيسية", Color(1.0, 0.20, 0.24), Color(0.19, 0.018, 0.035))
	content.add_child(home)
	home.pressed.connect(_home_from_pause)

	var footer := _make_label("جوبان للسباقات  •  تصدّر السباق", 12, Color(0.42, 0.65, 0.78))
	footer.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	content.add_child(footer)


func _build_main_menu() -> void:
	main_menu_overlay = Control.new()
	main_menu_overlay.name = "MainMenuOverlay"
	main_menu_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	main_menu_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	root_menu_layer_add(main_menu_overlay)

	var shade := ColorRect.new()
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.color = Color(0.004, 0.012, 0.035, 0.70)
	shade.mouse_filter = Control.MOUSE_FILTER_STOP
	main_menu_overlay.add_child(shade)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.offset_left = 18.0
	center.offset_right = -18.0
	center.offset_top = 10.0
	center.offset_bottom = -10.0
	main_menu_overlay.add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(460.0, 650.0)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.008, 0.035, 0.095, 0.98)
	style.border_color = Color(0.0, 0.72, 1.0, 1.0)
	style.set_border_width_all(3)
	style.set_corner_radius_all(24)
	style.shadow_color = Color(0.0, 0.48, 1.0, 0.38)
	style.shadow_size = 24
	style.content_margin_left = 30.0
	style.content_margin_right = 30.0
	style.content_margin_top = 30.0
	style.content_margin_bottom = 28.0
	panel.add_theme_stylebox_override("panel", style)
	center.add_child(panel)

	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 18)
	panel.add_child(content)

	var brand := _make_label("جوبان", 42, Color(0.92, 0.98, 1.0))
	brand.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	content.add_child(brand)
	var racing := _make_label("س ب ا ق", 21, Color(0.0, 0.78, 1.0))
	racing.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	content.add_child(racing)

	var line := ColorRect.new()
	line.custom_minimum_size.y = 3.0
	line.color = Color(0.0, 0.72, 1.0)
	content.add_child(line)

	var tagline := _make_label("سيطر على الحلبة  •  كن أسطورة", 13, Color(0.64, 0.79, 0.91))
	tagline.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	content.add_child(tagline)

	var event_heading := _make_label("اختر نوع السباق", 15, Color(0.0, 0.82, 1.0))
	event_heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	content.add_child(event_heading)
	var event_row := HBoxContainer.new()
	event_row.add_theme_constant_override("separation", 8)
	event_row.alignment = BoxContainer.ALIGNMENT_CENTER
	content.add_child(event_row)
	for event_index in range(RACE_EVENT_NAMES.size()):
		var event_button := _make_pause_button(RACE_EVENT_NAMES[event_index], Color(0.0, 0.72, 1.0), Color(0.012, 0.065, 0.12))
		event_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		event_button.custom_minimum_size = Vector2(0.0, 54.0)
		event_button.add_theme_font_size_override("font_size", 12)
		event_row.add_child(event_button)
		race_event_buttons.append(event_button)
		event_button.pressed.connect(_select_race_event.bind(event_index))
	_update_race_event_buttons()

	var mode_heading := _make_label("اختر فئة المركبة", 15, Color(0.0, 0.82, 1.0))
	mode_heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	content.add_child(mode_heading)
	race_mode_button = _make_pause_button("🏎  سيارة GT  •  اضغط للتبديل", Color(0.0, 0.78, 1.0), Color(0.012, 0.065, 0.12))
	race_mode_button.custom_minimum_size.y = 58.0
	race_mode_button.add_theme_font_size_override("font_size", 17)
	content.add_child(race_mode_button)
	race_mode_button.pressed.connect(_toggle_race_mode)

	var start := _make_pause_button("▶   ابدأ السباق", Color(0.02, 0.92, 0.34), Color(0.005, 0.15, 0.065))
	start.custom_minimum_size.y = 78.0
	start.add_theme_font_size_override("font_size", 25)
	content.add_child(start)
	start.pressed.connect(_start_race_from_menu)

	var garage := _make_pause_button("◆   ادخل المرآب", Color(0.0, 0.72, 1.0), Color(0.012, 0.065, 0.12))
	content.add_child(garage)
	garage.pressed.connect(_open_garage)

	career_label = _make_label("", 14, Color(0.72, 0.88, 1.0))
	career_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	content.add_child(career_label)
	_update_career_label()
	var footer := _make_label("حلبة الصحراء  •  %s  •  8 متسابقين" % RACE_EVENT_NAMES[selected_race_event], 13, Color(0.48, 0.68, 0.82))
	footer.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	content.add_child(footer)


func _build_garage() -> void:
	garage_overlay = Control.new()
	garage_overlay.name = "GarageOverlay"
	garage_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	garage_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	garage_overlay.visible = false
	root_menu_layer_add(garage_overlay)

	var shade := ColorRect.new()
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.color = Color(0.003, 0.009, 0.025, 0.82)
	shade.mouse_filter = Control.MOUSE_FILTER_STOP
	garage_overlay.add_child(shade)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.offset_left = 18.0
	center.offset_right = -18.0
	garage_overlay.add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(460.0, 620.0)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.008, 0.035, 0.095, 0.99)
	style.border_color = Color(0.0, 0.78, 1.0, 1.0)
	style.set_border_width_all(3)
	style.set_corner_radius_all(22)
	style.content_margin_left = 28.0
	style.content_margin_right = 28.0
	style.content_margin_top = 26.0
	style.content_margin_bottom = 24.0
	panel.add_theme_stylebox_override("panel", style)
	center.add_child(panel)

	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(0.0, 560.0)
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	panel.add_child(scroll)
	var content := VBoxContainer.new()
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.add_theme_constant_override("separation", 12)
	scroll.add_child(content)
	var title := _make_label("جوبان  /  المرآب", 27, Color(0.92, 0.98, 1.0))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	content.add_child(title)
	var subtitle := _make_label("اختر مركبتك  •  اصنع مجدك", 13, Color(0.0, 0.78, 1.0))
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	content.add_child(subtitle)
	var balance := _make_label("", 15, Color(0.68, 0.86, 1.0))
	balance.name = "GarageBalance"
	balance.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	content.add_child(balance)
	var car_title := _make_label("مجموعة المركبات", 16, Color(0.0, 0.82, 1.0))
	car_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	content.add_child(car_title)
	for car_index in range(CAR_NAMES.size()):
		var car_button := _make_pause_button("", Color(0.0, 0.72, 1.0), Color(0.012, 0.065, 0.12))
		car_button.name = "CarOption_%d" % car_index
		car_button.custom_minimum_size.y = 62.0
		content.add_child(car_button)
		car_button.pressed.connect(_buy_or_select_car.bind(car_index))
	var paint_title := _make_label("ألوان الطلاء", 16, Color(0.0, 0.82, 1.0))
	paint_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	content.add_child(paint_title)
	for paint_index in range(CAR_PAINTS.size()):
		var paint_button := _make_pause_button(CAR_PAINT_NAMES[paint_index], CAR_PAINTS[paint_index], Color(0.012, 0.065, 0.12))
		paint_button.name = "PaintOption_%d" % paint_index
		paint_button.custom_minimum_size.y = 58.0
		paint_button.add_theme_color_override("font_color", CAR_PAINTS[paint_index].lightened(0.2))
		content.add_child(paint_button)
		paint_button.pressed.connect(_select_car_paint.bind(paint_index))
	var upgrade_title := _make_label("تطوير الأداء", 16, Color(0.0, 0.82, 1.0))
	upgrade_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	content.add_child(upgrade_title)
	for upgrade_type in ["engine", "handling", "nitro"]:
		var upgrade_button := _make_pause_button("", Color(0.0, 0.72, 1.0), Color(0.012, 0.065, 0.12))
		upgrade_button.name = "Upgrade_" + upgrade_type
		upgrade_button.custom_minimum_size.y = 48.0
		content.add_child(upgrade_button)
		upgrade_button.pressed.connect(_buy_car_upgrade.bind(upgrade_type))
	var back := _make_pause_button("←   العودة للقائمة الرئيسية", Color(0.0, 0.62, 1.0), Color(0.012, 0.075, 0.18))
	content.add_child(back)
	back.pressed.connect(_close_garage)
	_update_garage_balance()

func _open_garage() -> void:
	if main_menu_overlay != null:
		main_menu_overlay.visible = false
	if garage_overlay != null:
		garage_overlay.visible = true
	_update_garage_balance()

func _close_garage() -> void:
	if garage_overlay != null:
		garage_overlay.visible = false
	if main_menu_overlay != null:
		main_menu_overlay.visible = true

func _buy_car_upgrade(upgrade_type: String) -> void:
	var current_level := 0
	match upgrade_type:
		"engine":
			current_level = engine_upgrade
		"handling":
			current_level = handling_upgrade
		"nitro":
			current_level = nitro_upgrade
		_:
			return
	if current_level >= UPGRADE_MAX_LEVEL:
		return
	var cost: int = UPGRADE_COSTS[current_level]
	if coins < cost:
		return
	coins -= cost
	match upgrade_type:
		"engine":
			engine_upgrade += 1
		"handling":
			handling_upgrade += 1
		"nitro":
			nitro_upgrade += 1
	_save_career()
	_update_garage_balance()
	_update_career_label()


func _get_car_speed_multiplier() -> float:
	match selected_car:
		1:
			return 0.94
		2:
			return 1.12
		_:
			return 1.0


func _get_car_acceleration_multiplier() -> float:
	match selected_car:
		1:
			return 1.18
		2:
			return 1.04
		_:
			return 1.0


func _get_car_handling_multiplier() -> float:
	match selected_car:
		1:
			return 0.94
		2:
			return 1.12
		_:
			return 1.0


func _get_car_nitro_multiplier() -> float:
	match selected_car:
		1:
			return 1.08
		2:
			return 0.92
		_:
			return 1.0


func _get_upgraded_max_speed() -> float:
	return MAX_SPEED * _get_car_speed_multiplier() * (1.0 + float(engine_upgrade) * 0.07)


func _get_upgraded_acceleration() -> float:
	return ACCELERATION * _get_car_acceleration_multiplier() * (1.0 + float(engine_upgrade) * 0.12)


func _get_upgraded_handling() -> float:
	return _get_car_handling_multiplier() * (1.0 + float(handling_upgrade) * 0.14)


func _get_upgraded_nitro_capacity() -> float:
	return 100.0 * _get_car_nitro_multiplier() + float(nitro_upgrade) * 20.0


func _buy_or_select_car(car_index: int) -> void:
	if car_index < 0 or car_index >= CAR_NAMES.size():
		return
	if not unlocked_cars.has(car_index):
		var cost: int = CAR_COSTS[car_index]
		if coins < cost:
			return
		coins -= cost
		unlocked_cars.append(car_index)
	selected_car = car_index
	_apply_selected_car_model()
	_save_career()
	_update_garage_balance()
	_update_career_label()


func _apply_selected_car_model() -> void:
	if car_visual == null:
		return
	if ResourceLoader.exists("res://assets/jopan_gt_race_car.glb"):
		if car_style_details != null and is_instance_valid(car_style_details):
			car_style_details.queue_free()
		car_style_details = null
		match selected_car:
			1:
				car_visual.scale = Vector3(1.04, 1.04, 1.0)
			2:
				car_visual.scale = Vector3(1.03, 0.98, 1.08)
			_:
				car_visual.scale = Vector3.ONE
		_apply_car_paint()
		return
	if car_style_details != null and is_instance_valid(car_style_details):
		car_style_details.queue_free()
	car_style_details = Node3D.new()
	car_style_details.name = "SelectedCarStyle"
	car_visual.add_child(car_style_details)
	var carbon := _make_material(Color(0.018, 0.028, 0.04), 0.68, 0.24)
	var accent := _make_material(Color(0.0, 0.72, 0.95), 0.48, 0.2)
	match selected_car:
		1:
			car_visual.scale = Vector3(1.04, 1.06, 1.0)
			_add_box(car_style_details, Vector3(0.72, 0.20, 0.58), Vector3(0.0, 1.64, 0.08), carbon)
			for side in [-1.0, 1.0]:
				_add_box(car_style_details, Vector3(0.16, 0.18, 2.42), Vector3(side * 1.06, 0.76, 0.18), carbon)
				_add_box(car_style_details, Vector3(0.10, 0.08, 0.54), Vector3(side * 1.12, 0.72, 0.82), accent)
		2:
			car_visual.scale = Vector3(1.03, 0.95, 1.12)
			_add_box(car_style_details, Vector3(2.18, 0.12, 0.34), Vector3(0.0, 1.63, 1.94), carbon)
			for side in [-1.0, 1.0]:
				_add_box(car_style_details, Vector3(0.13, 0.42, 0.14), Vector3(side * 0.72, 1.39, 1.86), carbon)
				var blade := _add_box(car_style_details, Vector3(0.46, 0.07, 0.25), Vector3(side * 0.80, 0.54, -1.98), accent)
				blade.rotation.y = side * -0.18
		_:
			car_visual.scale = Vector3.ONE
	_apply_car_paint()


func _select_car_paint(paint_index: int) -> void:
	if paint_index < 0 or paint_index >= CAR_PAINTS.size():
		return
	selected_paint = paint_index
	_apply_car_paint()
	_save_career()
	_update_garage_balance()

func _apply_car_paint() -> void:
	if car_visual == null:
		return
	var selected_color: Color = CAR_PAINTS[clampi(selected_paint, 0, CAR_PAINTS.size() - 1)]
	if mat_car != null:
		mat_car.albedo_color = selected_color
	# Preserve the imported car's embedded textures while tinting its painted body.
	var imported_body := car_visual.find_child("Body", true, false) as MeshInstance3D
	if imported_body != null and imported_body.mesh != null:
		for surface_index in range(imported_body.mesh.get_surface_count()):
			var source_material := imported_body.get_active_material(surface_index) as StandardMaterial3D
			if source_material != null:
				var paint_material := source_material.duplicate() as StandardMaterial3D
				paint_material.albedo_color = selected_color
				imported_body.set_surface_override_material(surface_index, paint_material)

func _update_garage_balance() -> void:
	if garage_overlay == null:
		return
	var balance := garage_overlay.find_child("GarageBalance", true, false) as Label
	if balance != null:
		balance.text = "الرصيد  %d    •    %s  •  %s" % [coins, CAR_NAMES[selected_car], CAR_PAINT_NAMES[selected_paint]]
	for car_index in range(CAR_NAMES.size()):
		var car_button := garage_overlay.find_child("CarOption_%d" % car_index, true, false) as Button
		if car_button == null:
			continue
		if unlocked_cars.has(car_index):
			car_button.text = ("%s  •  تم الاختيار" if selected_car == car_index else "%s  •  اختيار") % CAR_NAMES[car_index]
			car_button.disabled = selected_car == car_index
			car_button.modulate = Color(1.0, 1.0, 1.0, 1.0) if selected_car == car_index else Color(0.78, 0.9, 1.0, 1.0)
		else:
			car_button.text = "%s  •  مقفلة  •  %d رصيد" % [CAR_NAMES[car_index], CAR_COSTS[car_index]]
			car_button.disabled = coins < CAR_COSTS[car_index]
			car_button.modulate = Color(0.62, 0.68, 0.76, 0.92)
	for paint_index in range(CAR_PAINTS.size()):
		var paint_button := garage_overlay.find_child("PaintOption_%d" % paint_index, true, false) as Button
		if paint_button != null:
			paint_button.text = ("✓  " if paint_index == selected_paint else "") + CAR_PAINT_NAMES[paint_index]
			paint_button.modulate = Color(1.0, 1.0, 1.0, 1.0) if paint_index == selected_paint else Color(0.72, 0.82, 0.9, 0.88)
	var upgrade_levels := {"engine": engine_upgrade, "handling": handling_upgrade, "nitro": nitro_upgrade}
	var upgrade_titles := {"engine": "المحرك", "handling": "التحكم", "nitro": "النيترو"}
	for upgrade_type in ["engine", "handling", "nitro"]:
		var level: int = upgrade_levels[upgrade_type]
		var upgrade_button := garage_overlay.find_child("Upgrade_" + upgrade_type, true, false) as Button
		if upgrade_button == null:
			continue
		if level >= UPGRADE_MAX_LEVEL:
			upgrade_button.text = "%s  •  أقصى مستوى %d/3" % [upgrade_titles[upgrade_type], level]
			upgrade_button.disabled = true
		else:
			var cost: int = UPGRADE_COSTS[level]
			upgrade_button.text = "%s  •  المستوى %d → %d  •  %d رصيد" % [upgrade_titles[upgrade_type], level, level + 1, cost]
			upgrade_button.disabled = coins < cost

func root_menu_layer_add(overlay: Control) -> void:
	var menu_layer := CanvasLayer.new()
	menu_layer.name = "MainMenuLayer"
	add_child(menu_layer)
	menu_layer.add_child(overlay)

func _select_race_event(event_index: int) -> void:
	if event_index < 0 or event_index >= RACE_EVENT_NAMES.size():
		return
	selected_race_event = event_index
	_update_world_atmosphere()
	_rebuild_race_environment()
	var speed_range: Vector2 = RACE_EVENT_RIVAL_SPEEDS[selected_race_event]
	for rival_index in range(rival_speeds.size()):
		rival_speeds[rival_index] = rng.randf_range(speed_range.x, speed_range.y)
	_update_race_event_buttons()
	if status_label != null:
		status_label.text = "تم اختيار %s" % RACE_EVENT_NAMES[selected_race_event]

func _rebuild_race_environment() -> void:
	if race_environment_root != null and is_instance_valid(race_environment_root):
		remove_child(race_environment_root)
		race_environment_root.queue_free()
	_create_race_environment()
	_build_track()

func _update_race_event_buttons() -> void:
	for event_index in range(race_event_buttons.size()):
		var event_button := race_event_buttons[event_index]
		var selected := event_index == selected_race_event
		event_button.text = ("✓ " if selected else "") + RACE_EVENT_BUTTON_NAMES[event_index]
		event_button.modulate = Color(0.55, 1.0, 1.0) if selected else Color.WHITE

func _start_race_from_menu() -> void:
	if main_menu_overlay != null:
		main_menu_overlay.visible = false
	if pause_overlay != null:
		pause_overlay.visible = false
	race_paused = false
	_restart_race()



func _show_race_result() -> void:
	if pause_overlay == null:
		return
	pause_overlay.visible = true
	for child in pause_overlay.get_children():
		if child.name == "ResultPanel":
			child.queue_free()
	var panel := PanelContainer.new()
	panel.name = "ResultPanel"
	panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	panel.position = Vector2(-210.0, -175.0)
	panel.custom_minimum_size = Vector2(420.0, 350.0)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.008, 0.035, 0.095, 0.98)
	style.border_color = Color(0.0, 0.82, 1.0, 1.0)
	style.set_border_width_all(3)
	style.set_corner_radius_all(22)
	style.content_margin_left = 28.0
	style.content_margin_right = 28.0
	style.content_margin_top = 24.0
	style.content_margin_bottom = 24.0
	panel.add_theme_stylebox_override("panel", style)
	pause_overlay.add_child(panel)
	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 16)
	panel.add_child(content)
	var title := _make_label("اكتمل السباق", 30, Color(0.25, 1.0, 0.68))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	content.add_child(title)
	var rank := _make_label("المركز النهائي   %02d / 08" % _get_player_rank(), 20, Color(0.95, 0.98, 1.0))
	rank.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	content.add_child(rank)
	var reward := maxi(50, 250 - (_get_player_rank() - 1) * 25)
	var stats := _make_label("المسافة  %03d م\nالمكافأة  +%d رصيد" % [int(distance_done), reward], 17, Color(0.55, 0.83, 1.0))
	stats.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	content.add_child(stats)
	var replay := _make_pause_button("↻   سباق جديد", Color(0.02, 0.88, 0.30), Color(0.005, 0.12, 0.055))
	content.add_child(replay)
	replay.pressed.connect(_replay_race)
	var home := _make_pause_button("⌂   القائمة الرئيسية", Color(0.0, 0.62, 1.0), Color(0.012, 0.075, 0.18))
	content.add_child(home)
	home.pressed.connect(_home_from_pause)


func _make_pause_button(caption: String, border_color: Color, fill_color: Color) -> Button:
	var button := Button.new()
	button.text = caption
	button.custom_minimum_size = Vector2(0.0, 66.0)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.focus_mode = Control.FOCUS_NONE
	button.add_theme_font_size_override("font_size", 22)
	button.add_theme_color_override("font_color", Color(0.96, 0.99, 1.0))
	button.add_theme_color_override("font_hover_color", Color.WHITE)
	var normal := StyleBoxFlat.new()
	normal.bg_color = fill_color
	normal.border_color = border_color
	normal.set_border_width_all(2)
	normal.set_corner_radius_all(13)
	normal.content_margin_left = 18.0
	normal.content_margin_right = 18.0
	var hover := normal.duplicate() as StyleBoxFlat
	hover.bg_color = fill_color.lightened(0.18)
	hover.border_color = border_color.lightened(0.2)
	var pressed := normal.duplicate() as StyleBoxFlat
	pressed.bg_color = fill_color.lightened(0.28)
	button.add_theme_stylebox_override("normal", normal)
	button.add_theme_stylebox_override("hover", hover)
	button.add_theme_stylebox_override("pressed", pressed)
	return button

func _add_touch_button(root: Control, caption: String, offset: Vector2, button_size: Vector2, action: String) -> void:
	var button := Button.new()
	button.text = caption
	button.size = button_size
	button.focus_mode = Control.FOCUS_NONE
	button.anchor_left = 1.0 if offset.x < 0 else 0.0
	button.anchor_right = button.anchor_left
	button.anchor_top = 1.0
	button.anchor_bottom = 1.0
	button.offset_left = offset.x
	button.offset_right = offset.x + button_size.x
	button.offset_top = offset.y
	button.offset_bottom = offset.y + button_size.y
	button.add_theme_font_size_override("font_size", 19 if caption.length() < 4 else 14)
	var normal := StyleBoxFlat.new()
	normal.bg_color = Color(0.025, 0.10, 0.16, 0.88)
	normal.border_color = Color(0.0, 0.72, 0.95, 0.95)
	normal.set_border_width_all(2)
	normal.set_corner_radius_all(16)
	button.add_theme_stylebox_override("normal", normal)
	var pressed := normal.duplicate() as StyleBoxFlat
	pressed.bg_color = Color(0.0, 0.48, 0.68, 0.96)
	button.add_theme_stylebox_override("pressed", pressed)
	root.add_child(button)
	button.button_down.connect(_set_touch_action.bind(action, true))
	button.button_up.connect(_set_touch_action.bind(action, false))

func _set_touch_action(action: String, pressed: bool) -> void:
	match action:
		"left": touch_left = pressed
		"right": touch_right = pressed
		"accel": touch_accel = pressed
		"brake": touch_brake = pressed
		"nitro": touch_nitro = pressed
		"drift": touch_drift = pressed
		"climb": touch_climb = pressed
		"descend": touch_descend = pressed

func _make_label(text_value: String, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text_value
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.65))
	label.add_theme_constant_override("shadow_offset_x", 2)
	label.add_theme_constant_override("shadow_offset_y", 2)
	return label

func _setup_engine_audio() -> void:
	# Godot Web's default single-threaded audio path does not support procedural AudioStreamGenerator playback.
	# Keep the game playable in browsers; native Android builds retain the full procedural engine/skid/impact audio.
	if OS.has_feature("web"):
		return
	# Procedural engine loop: no downloaded assets, APIs, or external dependencies.
	var engine_stream := AudioStreamGenerator.new()
	engine_stream.mix_rate = 22050.0
	engine_stream.buffer_length = 0.12
	engine_audio_player = AudioStreamPlayer.new()
	engine_audio_player.name = "ProceduralEngineAudio"
	engine_audio_player.stream = engine_stream
	engine_audio_player.volume_db = -10.0
	add_child(engine_audio_player)
	engine_audio_player.play()
	engine_audio_playback = engine_audio_player.get_stream_playback() as AudioStreamGeneratorPlayback


func _process(delta: float) -> void:
	impact_audio_timer = maxf(impact_audio_timer - delta, 0.0)
	if engine_audio_playback != null:
		var frames_available := engine_audio_playback.get_frames_available()
		var sample_rate := 22050.0
		var accelerating := Input.is_action_pressed("accelerate") or touch_accel
		var braking := Input.is_action_pressed("brake") or touch_brake
		var nitro_active := (Input.is_action_pressed("nitro") or touch_nitro) and nitro > 0.0
		var audio_enabled := race_started and not race_paused
		var base_frequency := 42.0 + speed_mps * 1.65 + (18.0 if nitro_active else 0.0)
		var amplitude := (0.055 + (0.035 if accelerating else 0.0)) if audio_enabled else 0.0
		var skid_active := audio_enabled and (drifting or braking) and speed_mps > 8.0
		for frame_index in range(frames_available):
			var fundamental := sin(engine_audio_phase)
			var harmonic := sin(engine_audio_phase * 2.01) * 0.24
			var sample := (fundamental + harmonic) * amplitude
			if skid_active:
				var skid_tone := sin(skid_audio_phase) * 0.022
				var tire_grit := sin(skid_audio_phase * 3.7) * 0.009
				sample += skid_tone + tire_grit
				skid_audio_phase = fposmod(skid_audio_phase + TAU * (145.0 + speed_mps * 1.4) / sample_rate, TAU)
			if impact_audio_timer > 0.0 and audio_enabled:
				var impact_envelope := minf(impact_audio_timer * 5.0, 1.0)
				sample += (sin(engine_audio_phase * 5.3) * 0.075 + sin(engine_audio_phase * 9.1) * 0.035) * impact_envelope
			engine_audio_playback.push_frame(Vector2(sample, sample))
			engine_audio_phase = fposmod(engine_audio_phase + TAU * base_frequency / sample_rate, TAU)



	if car != null and camera_rig != null:
		# Keep the follow camera smooth without moving physics objects here.
		var target := car.global_position + Vector3(0, 3.7, 8.8)
		camera_rig.global_position = camera_rig.global_position.lerp(target, minf(6.0 * delta, 1.0))

func _setup_input() -> void:
	_add_key_action("steer_left", [KEY_A, KEY_LEFT])
	_add_key_action("steer_right", [KEY_D, KEY_RIGHT])
	_add_key_action("accelerate", [KEY_W, KEY_UP])
	_add_key_action("brake", [KEY_S, KEY_DOWN])
	_add_key_action("nitro", [KEY_SPACE, KEY_SHIFT])
	_add_key_action("handbrake", [KEY_CTRL, KEY_X])

func _add_key_action(action_name: String, keys: Array[int]) -> void:
	if not InputMap.has_action(action_name):
		InputMap.add_action(action_name)
	for keycode in keys:
		var event := InputEventKey.new()
		event.physical_keycode = keycode
		InputMap.action_add_event(action_name, event)

func _get_vehicle_speed_multiplier() -> float:
	match vehicle_class:
		1:
			return 1.35
		2:
			return 1.18
		3:
			return 1.62
		_:
			return 1.0


func _physics_process(delta: float) -> void:
	if race_paused:
		return
	if not race_started:
		countdown_remaining = maxf(countdown_remaining - delta, 0.0)
		if countdown_remaining > 0.0:
			_update_start_lights()
			_update_hud()
			return
		race_started = true
		_update_start_lights()
		status_label.text = "انطلق!  •  بداية السباق"
		status_label.add_theme_color_override("font_color", Color(0.25, 1.0, 0.62))
	var brake_active := false
	if race_finished:
		speed_mps = move_toward(speed_mps, 0.0, HYPERCAR_BRAKE_DECELERATION * delta)
	else:
		var accelerating := Input.is_action_pressed("accelerate") or touch_accel
		var braking := Input.is_action_pressed("brake") or touch_brake
		brake_active = braking
		var using_nitro := (Input.is_action_pressed("nitro") or touch_nitro) and nitro > 0.0 and speed_mps > 8.0
		if accelerating:
			var damage_speed_limit := _get_upgraded_max_speed() * _get_vehicle_speed_multiplier() * (0.62 if robot_mode else 1.0) * (1.0 - car_damage * 0.0035)
			speed_mps = move_toward(speed_mps, damage_speed_limit, _get_upgraded_acceleration() * delta)
		else:
			speed_mps = move_toward(speed_mps, 8.0, 8.0 * delta)
		if braking:
			speed_mps = move_toward(speed_mps, 0.0, HYPERCAR_BRAKE_DECELERATION * delta)
		if using_nitro:
			speed_mps = minf(speed_mps + (30.0 if vehicle_class == 3 else 26.0 if formula_one_mode else 20.0) * delta, _get_upgraded_max_speed() * _get_vehicle_speed_multiplier() * (0.62 if robot_mode else 1.0) * (1.0 - car_damage * 0.0035) + 12.0 + float(engine_upgrade) * 2.0)
			nitro = maxf(nitro - 24.0 * delta, 0.0)
		else:
			nitro = minf(nitro + 5.0 * delta, _get_upgraded_nitro_capacity())

	_set_brake_lights(brake_active)
	var handbrake_pressed := Input.is_action_pressed("handbrake") or touch_drift
	var nitro_requested := (Input.is_action_pressed("nitro") or touch_nitro) and nitro > 0.0 and speed_mps > 8.0 and not race_finished
	drifting = handbrake_pressed and speed_mps > 12.0 and not race_finished
	if nitro_particles != null:
		nitro_particles.emitting = nitro_requested
	if drift_particles != null:
		drift_particles.emitting = drifting and absf(car.velocity.x) > 1.4
	var steering_input := Input.get_axis("steer_left", "steer_right")
	if touch_left:
		steering_input -= 1.0
	if touch_right:
		steering_input += 1.0
	steering_input = clampf(steering_input, -1.0, 1.0)

	# Adapted from the MIT-licensed Kenney Starter Kit Racing handling approach:
	# speed-sensitive grip, wheel response and a controllable loose drift state.
	var steering_response := 5.2 if drifting else 8.5
	steering_smoothed = lerpf(steering_smoothed, steering_input, 1.0 - exp(-steering_response * delta))
	var damage_handling_factor := _get_upgraded_handling() * (1.0 - car_damage * 0.002)
	var speed_ratio := clampf(speed_mps / 72.0, 0.0, 1.0)
	var normal_lateral_speed := (3.4 + speed_mps * 0.105) * damage_handling_factor
	var drift_lateral_speed := 3.0 + speed_mps * 0.19
	if vehicle_class == 2:
		# Motorcycle steering is narrower; the rider leans into the turn.
		normal_lateral_speed = (3.0 + speed_mps * 0.082) * damage_handling_factor
		drift_lateral_speed = 2.6 + speed_mps * 0.13
	# Convert the Unity front-axle steering limit (26 degrees) into a smooth Godot arcade steering ratio.
	var front_steer_angle := deg_to_rad(HYPERCAR_STEER_ANGLE) * steering_smoothed
	var steering_geometry_ratio := sin(front_steer_angle) / sin(deg_to_rad(HYPERCAR_STEER_ANGLE))
	var lateral_target := steering_geometry_ratio * (drift_lateral_speed if drifting else normal_lateral_speed)
	# Speed-dependent aerodynamic load increases tyre grip at high speed.
	# CharacterBody3D is kinematic, so the Unity AddForce equivalent is applied to lateral grip.
	var aero_speed := clampf(speed_mps / 72.0, 0.0, 1.5)
	var downforce_load := 1.0 + (HYPERCAR_DOWNFORCE / 120.0) * aero_speed * aero_speed * 0.22
	var normal_grip := (6.0 + speed_mps * 0.085) * downforce_load
	var drift_grip := (1.8 + speed_mps * 0.032) * lerpf(1.0, downforce_load, 0.38)
	if vehicle_class == 2:
		normal_grip *= 1.12
		drift_grip *= 1.08
	var lateral_grip := drift_grip if drifting else normal_grip
	# Retain lateral momentum during a drift instead of snapping instantly to the new lane.
	car.velocity.x = move_toward(car.velocity.x, lateral_target, lateral_grip * delta)
	if drifting:
		speed_mps = maxf(speed_mps - (2.0 + speed_ratio * 1.4) * delta, 12.0)
	car.velocity.z = -speed_mps
	car.move_and_slide()

	# Wheel rotation and front-wheel steering follow the vehicle's actual speed.
	for wheel_index in range(wheel_assemblies.size()):
		var wheel_mount := wheel_assemblies[wheel_index]
		wheel_mount.rotate_object_local(Vector3.RIGHT, speed_mps * delta / 0.43)
		var is_front_wheel := wheel_index % 4 < 2
		var steer_angle := -steering_smoothed * (0.19 + speed_ratio * 0.035) if is_front_wheel else 0.0
		wheel_mount.rotation.y = lerpf(wheel_mount.rotation.y, steer_angle, 9.0 * delta)

	var edge_limit := 8.6
	if absf(car.position.x) > edge_limit:
		car.position.x = clampf(car.position.x, -edge_limit, edge_limit)
		car.velocity.x *= -0.22
		speed_mps = maxf(speed_mps - 8.0 * delta, 0.0)

	# Tire slip drives body yaw; steering response is softened as speed rises.
	var slip_angle := clampf(car.velocity.x / maxf(speed_mps, 8.0), -0.42, 0.42)
	var yaw_target := -steering_smoothed * (0.075 + speed_ratio * 0.045) - slip_angle * (0.72 if drifting else 0.24)
	drift_yaw = lerp_angle(drift_yaw, yaw_target, (3.8 if drifting else 7.0) * delta)
	var body_roll := -steering_smoothed * (0.13 if drifting else 0.075)
	if vehicle_class == 2:
		body_roll = _get_motorcycle_lean(steering_smoothed, speed_mps)
	car_visual.rotation.z = lerpf(car_visual.rotation.z, body_roll, 7.0 * delta)
	var flight_pitch_input := _update_flight_altitude(delta)
	var aircraft_pitch := -0.10 - flight_pitch_input * 0.12 if (Input.is_action_pressed("accelerate") or touch_accel or flight_pitch_input > 0.0) else 0.035 - flight_pitch_input * 0.12
	car_visual.rotation.x = lerpf(car_visual.rotation.x, aircraft_pitch if vehicle_class == 3 else 0.0, 3.0 * delta)
	if vehicle_class == 3:
		car.position.y = move_toward(car.position.y, flight_altitude + sin(Time.get_ticks_msec() * 0.0018) * 0.12, 4.0 * delta)
	else:
		car.position.y = move_toward(car.position.y, 0.42, 4.0 * delta)
	car_visual.rotation.y = lerpf(car_visual.rotation.y, drift_yaw, 6.0 * delta)
	_update_rivals(delta)
	_check_rival_collisions(delta)
	collision_flash_time = maxf(collision_flash_time - delta, 0.0)

	distance_done = clampf(-car.position.z, 0.0, TRACK_LENGTH)
	_update_race_progress()
	if distance_done >= TRACK_LENGTH and not race_finished:
		race_finished = true
		_record_race_result()
		status_label.text = "النهاية  •  المركز %02d / 08" % _get_player_rank()
		status_label.add_theme_color_override("font_color", Color(0.25, 1.0, 0.62))
	_update_camera(delta)
	_update_hud()


func _update_camera(_delta: float) -> void:
	if camera == null:
		return
	var target_point := car.global_position + Vector3(0, 0.9, -16.0)
	camera.look_at(target_point, Vector3.UP)
	var speed_ratio := clampf(speed_mps / (MAX_SPEED + 12.0), 0.0, 1.0)
	var target_fov := 76.0 + speed_ratio * 5.0
	if (Input.is_action_pressed("nitro") or touch_nitro) and nitro > 0.0:
		target_fov += 3.0
	camera.fov = lerpf(camera.fov, target_fov, 4.0 * get_physics_process_delta_time())

func _update_hud() -> void:
	if not race_started:
		status_label.text = "استعد  •  %d" % int(ceil(countdown_remaining))
		status_label.add_theme_color_override("font_color", Color(1.0, 0.72, 0.25))
		return
	speed_label.text = str(int(round(speed_mps * 3.6))).pad_zeros(3)
	distance_label.text = "المسافة  %03d / 560 م" % int(distance_done)
	checkpoint_label.text = "نقطة تفتيش  %d / 3" % checkpoint_index
	rank_label.text = "المركز  %02d / 08" % _get_player_rank()
	if car_damage >= 70.0 and not race_finished:
		status_label.text = "ضرر خطير  •  %d%%" % int(car_damage)
		status_label.add_theme_color_override("font_color", Color(1.0, 0.2, 0.16))
	nitro_bar.value = nitro
	if collision_flash_time > 0.0:
		status_label.text = "اصطدام  •  انخفضت السرعة"
		status_label.add_theme_color_override("font_color", Color(1.0, 0.32, 0.24))
	elif not race_finished:
		if speed_mps < 2.0:
			status_label.text = "استعد  •  اضغط انطلق"
		elif speed_mps > 70.0:
			status_label.text = "نيترو  •  أقصى سرعة"
		elif drifting:
			status_label.text = "انجراف  •  حافظ على المسار"
		else:
			status_label.text = "السباق مستمر"

func _update_race_progress() -> void:
	var checkpoint_distances: Array[float] = [140.0, 280.0, 420.0]
	while checkpoint_index < checkpoint_distances.size() and distance_done >= checkpoint_distances[checkpoint_index]:
		checkpoint_index += 1

func _get_player_rank() -> int:
	var rank := 1
	for rival in rivals:
		var rival_distance := clampf(-rival.position.z, 0.0, TRACK_LENGTH)
		if rival_distance > distance_done:
			rank += 1
	return rank


func _load_career_save() -> void:
	var save := ConfigFile.new()
	var error := save.load("user://jopan_racing_save.cfg")
	if error == OK:
		coins = int(save.get_value("career", "coins", 0))
		engine_upgrade = clampi(int(save.get_value("career", "engine_upgrade", 0)), 0, UPGRADE_MAX_LEVEL)
		handling_upgrade = clampi(int(save.get_value("career", "handling_upgrade", 0)), 0, UPGRADE_MAX_LEVEL)
		nitro_upgrade = clampi(int(save.get_value("career", "nitro_upgrade", 0)), 0, UPGRADE_MAX_LEVEL)
		selected_paint = clampi(int(save.get_value("career", "selected_paint", 1)), 0, CAR_PAINTS.size() - 1)
		selected_car = clampi(int(save.get_value("career", "selected_car", 0)), 0, CAR_NAMES.size() - 1)
		var saved_unlocked: Array = save.get_value("career", "unlocked_cars", [0])
		unlocked_cars.clear()
		for saved_car_id in saved_unlocked:
			var safe_car_id := int(saved_car_id)
			if safe_car_id >= 0 and safe_car_id < CAR_NAMES.size() and not unlocked_cars.has(safe_car_id):
				unlocked_cars.append(safe_car_id)
		if not unlocked_cars.has(0):
			unlocked_cars.push_front(0)
		if not unlocked_cars.has(selected_car):
			selected_car = 0
		races_completed = int(save.get_value("career", "races_completed", 0))
		best_rank = int(save.get_value("career", "best_rank", 8))
		best_distance = float(save.get_value("career", "best_distance", 0.0))

func _save_career() -> void:
	var save := ConfigFile.new()
	save.set_value("career", "coins", coins)
	save.set_value("career", "engine_upgrade", engine_upgrade)
	save.set_value("career", "handling_upgrade", handling_upgrade)
	save.set_value("career", "nitro_upgrade", nitro_upgrade)
	save.set_value("career", "selected_paint", selected_paint)
	save.set_value("career", "selected_car", selected_car)
	save.set_value("career", "unlocked_cars", unlocked_cars)
	save.set_value("career", "races_completed", races_completed)
	save.set_value("career", "best_rank", best_rank)
	save.set_value("career", "best_distance", best_distance)
	var error := save.save("user://jopan_racing_save.cfg")
	if error != OK:
		push_warning("Could not save career progress: %s" % error_string(error))

func _record_race_result() -> void:
	var final_rank := _get_player_rank()
	var base_reward := maxi(50, 250 - (final_rank - 1) * 25)
	var reward := roundi(float(base_reward) * RACE_EVENT_REWARD_MULTIPLIERS[selected_race_event])
	coins += reward
	races_completed += 1
	best_rank = mini(best_rank, final_rank)
	best_distance = maxf(best_distance, distance_done)
	_save_career()
	_update_career_label()
	status_label.text = "النهاية  •  +%d عملة" % reward
	_show_race_result()

func _update_career_label() -> void:
	if career_label == null:
		return
	career_label.text = "الرصيد  %d   •   السباقات  %d   •   أفضل مركز  #%02d" % [coins, races_completed, best_rank]


func _restart_race() -> void:
	race_finished = false
	car_damage = 0.0
	_update_damage_visuals()
	race_paused = false
	if pause_button != null:
		pause_button.text = "إيقاف مؤقت"
	if pause_overlay != null:
		pause_overlay.visible = false
	race_started = false
	countdown_remaining = 3.0
	_update_start_lights()
	speed_mps = 0.0
	nitro = _get_upgraded_nitro_capacity()
	distance_done = 0.0
	checkpoint_index = 0
	drifting = false
	touch_left = false
	touch_right = false
	touch_accel = false
	touch_brake = false
	touch_nitro = false
	touch_drift = false
	car.position = Vector3(0, 0.42, 0)
	car.velocity = Vector3.ZERO
	car.rotation = Vector3.ZERO
	car_visual.rotation = Vector3.ZERO
	if robot_mode:
		_toggle_robot_form()
	for wheel_mount in wheel_assemblies:
		wheel_mount.rotation = Vector3.ZERO
	for index in range(rivals.size()):
		rivals[index].position = Vector3([-5.8, 5.8, -1.9, 2.0, -5.8, 5.8, 0.0][index], 0.0, -float(index + 1) * 66.0)
		var speed_range: Vector2 = RACE_EVENT_RIVAL_SPEEDS[selected_race_event]
		rival_speeds[index] = rng.randf_range(speed_range.x, speed_range.y)
		rival_lane_targets[index] = rivals[index].position.x
		rival_decision_timers[index] = rng.randf_range(0.8, 2.0)
	status_label.text = "استعد  •  اضغط انطلق"
	status_label.add_theme_color_override("font_color", Color(1.0, 0.72, 0.25))
	collision_cooldown = 0.0
	collision_flash_time = 0.0
	_update_camera(0.0)
	_update_hud()


func _toggle_pause() -> void:
	if race_finished:
		return
	race_paused = not race_paused
	if pause_button != null:
		pause_button.text = "متابعة" if race_paused else "إيقاف مؤقت"
	if pause_overlay != null:
		pause_overlay.visible = race_paused
	if race_paused:
		status_label.text = "متوقف مؤقتاً  •  السباق معلّق"
		status_label.add_theme_color_override("font_color", Color(1.0, 0.82, 0.38))
	else:
		status_label.text = "استؤنف السباق"
		status_label.add_theme_color_override("font_color", Color(0.25, 1.0, 0.62))

func _resume_race() -> void:
	if not race_paused:
		return
	_toggle_pause()

func _replay_race() -> void:
	_restart_race()

func _home_from_pause() -> void:
	_restart_race()
	race_paused = true
	if pause_overlay != null:
		pause_overlay.visible = false
	if main_menu_overlay != null:
		main_menu_overlay.visible = true
	status_label.text = "القائمة الرئيسية"


func _check_rival_collisions(delta: float) -> void:
	collision_cooldown = maxf(collision_cooldown - delta, 0.0)
	if collision_cooldown > 0.0 or race_finished:
		return
	for rival in rivals:
		var relative := rival.position - car.position
		if absf(relative.x) < 2.05 and absf(relative.z) < 3.1:
			speed_mps *= 0.52
			car_damage = minf(car_damage + 18.0, 100.0)
			_update_damage_visuals()
			car.velocity.x += -signf(relative.x) * 5.5
			car.position.x = clampf(car.position.x - signf(relative.x) * 0.65, -8.6, 8.6)
			collision_cooldown = 1.15
			collision_flash_time = 0.9
			impact_audio_timer = 0.32
			impact_particles.global_position = car.global_position + Vector3(-signf(relative.x) * 0.9, 0.72, -0.2)
			impact_particles.restart()
			status_label.text = "اصطدام  •  انخفضت السرعة"
			status_label.add_theme_color_override("font_color", Color(1.0, 0.32, 0.24))
			break

func _update_rivals(delta: float) -> void:
	if race_finished:
		return
	for index in range(rivals.size()):
		var rival := rivals[index]
		# Rivals scan nearby traffic and smoothly move toward a less crowded lane.
		rival_decision_timers[index] -= delta
		if rival_decision_timers[index] <= 0.0:
			rival_lane_targets[index] = _choose_rival_lane(index)
			rival_decision_timers[index] = rng.randf_range(1.4, 3.2)
		rival.position.x = move_toward(rival.position.x, rival_lane_targets[index], 4.8 * delta)
		# A small speed variation makes the pack feel less synchronized.
		var target_speed := clampf(rival_speeds[index], RIVAL_MIN_SPEED, RIVAL_MAX_SPEED)
		rival.position.z -= target_speed * delta
		if rival.position.z > car.position.z + 24.0:
			rival.position.z = car.position.z - rng.randf_range(150.0, 270.0)
			rival.position.x = [-6.0, -2.0, 2.0, 6.0][rng.randi_range(0, 3)]
			rival_lane_targets[index] = rival.position.x
			rival_decision_timers[index] = rng.randf_range(0.5, 1.5)

func _choose_rival_lane(rival_index: int) -> float:
	var lane_options: Array[float] = [-6.0, -2.0, 2.0, 6.0]
	var best_lane: float = lane_options[0]
	var best_score: float = 999.0
	var rival := rivals[rival_index]
	for lane in lane_options:
		var score := 0.0
		for other_index in range(rivals.size()):
			if other_index == rival_index:
				continue
			var other := rivals[other_index]
			var longitudinal_gap := absf(other.position.z - rival.position.z)
			if longitudinal_gap < 26.0 and absf(other.position.x - lane) < 2.8:
				score += 3.0
			elif longitudinal_gap < 44.0 and absf(other.position.x - lane) < 2.8:
				score += 1.0
		# Treat the player as traffic too, so rivals attempt to pass rather than stack up.
		var player_gap := absf(car.position.z - rival.position.z)
		if player_gap < 30.0 and absf(car.position.x - lane) < 3.0:
			score += 4.0
		elif player_gap < 48.0 and absf(car.position.x - lane) < 3.0:
			score += 1.5
		# Prefer not to make unnecessary lane changes when two lanes are equally clear.
		score += absf(rival.position.x - lane) * 0.08
		if score < best_score:
			best_score = score
			best_lane = lane
	return best_lane

func _add_static_box(parent: Node3D, dimensions: Vector3, position_value: Vector3) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.position = position_value
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = dimensions
	collision.shape = shape
	body.add_child(collision)
	parent.add_child(body)
	return body


func _add_ellipsoid(parent: Node3D, dimensions: Vector3, position_value: Vector3, material: Material) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = 1.0
	mesh.height = 2.0
	mesh.radial_segments = 16
	mesh.rings = 8
	instance.mesh = mesh
	instance.scale = dimensions * 0.5
	instance.position = position_value
	instance.material_override = material
	parent.add_child(instance)
	return instance

func _add_box(parent: Node3D, dimensions: Vector3, position_value: Vector3, material: Material) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = dimensions
	instance.mesh = mesh
	instance.material_override = material
	instance.position = position_value
	parent.add_child(instance)
	return instance

func _make_material(color: Color, metallic_value: float = 0.0, roughness_value: float = 0.8) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.metallic = metallic_value
	material.roughness = roughness_value
	return material
