extends Node
## JOPAN RACING presentation layer: cinematic night-city menu and visual treatment.
## Keeps the original Godot driving, race, garage and save systems intact.

var game: Node
var menu_layer: CanvasLayer
var menu_root: Control
var info_panel: PanelContainer
var info_text: Label
var manual_hide := false
var original_rig_position := Vector3(0.0, 3.7, 8.8)
var original_camera_position := Vector3(0.0, 0.85, 4.0)
var menu_camera_applied := false

func _ready() -> void:
	game = get_parent()
	if game == null:
		return
	# The game root builds its car, road and lighting in its own _ready().
	# Defer this layer so the cinematic treatment is applied after those nodes exist.
	call_deferred("_initialize_presentation")

func _initialize_presentation() -> void:
	if game == null or not is_instance_valid(game):
		return
	_apply_night_race_look()
	_build_city_landmarks()
	_apply_signature_car_finish()
	_build_gt_aero_details()
	_build_headlight_rig()
	_build_street_lights()
	_build_wet_road_glints()
	_build_drift_arena_details()
	_build_menu()
	if game.get("main_menu_overlay") != null:
		game.main_menu_overlay.visible = false

func _build_headlight_rig() -> void:
	var visual: Node3D = game.get("car_visual")
	if visual == null:
		return
	for side in [-1.0, 1.0]:
		var beam := SpotLight3D.new()
		beam.name = "LEDHeadlightBeam"
		beam.position = Vector3(side * 0.62, 0.82, -2.12)
		beam.rotation_degrees = Vector3(-3.0, 0.0, 0.0)
		beam.light_color = Color(0.72, 0.86, 1.0)
		beam.light_energy = 2.8
		beam.spot_range = 48.0
		beam.spot_angle = 30.0
		beam.shadow_enabled = false
		visual.add_child(beam)

func _build_street_lights() -> void:
	var root: Node3D = game.get("race_environment_root")
	if root == null:
		return
	var pole_mat := _material(Color(0.018, 0.028, 0.052), 0.72, 0.28)
	var lamp_mat := _material(Color(0.72, 0.86, 1.0), 0.12, 0.18)
	lamp_mat.emission_enabled = true
	lamp_mat.emission = Color(0.36, 0.62, 1.0)
	lamp_mat.emission_energy_multiplier = 2.4
	for index in range(10):
		var side := -1.0 if index % 2 == 0 else 1.0
		var z := -28.0 - float(index / 2) * 76.0
		var x := side * 13.8
		_add_box(root, Vector3(0.20, 8.2, 0.20), Vector3(x, 4.1, z), pole_mat)
		var arm := _add_box(root, Vector3(2.2, 0.16, 0.18), Vector3(x - side * 0.92, 8.0, z), pole_mat)
		arm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var lamp := _add_box(root, Vector3(0.72, 0.16, 0.42), Vector3(x - side * 1.75, 7.88, z), lamp_mat)
		lamp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var glow := OmniLight3D.new()
		glow.position = Vector3(x - side * 1.75, 7.65, z)
		glow.light_color = Color(0.42, 0.62, 1.0)
		glow.light_energy = 1.05
		glow.omni_range = 17.0
		glow.shadow_enabled = false
		root.add_child(glow)

func _build_wet_road_glints() -> void:
	var root: Node3D = game.get("race_environment_root")
	if root == null:
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = 290126
	var glint_colors: Array[Color] = [
		Color(0.10, 0.34, 0.62, 0.20),
		Color(0.62, 0.055, 0.10, 0.16),
		Color(0.62, 0.72, 0.92, 0.13)
	]
	for index in range(30):
		var material := _material(glint_colors[index % glint_colors.size()], 0.28, 0.10)
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		var streak := MeshInstance3D.new()
		var plane := PlaneMesh.new()
		plane.size = Vector2(rng.randf_range(0.10, 0.34), rng.randf_range(2.2, 7.5))
		streak.mesh = plane
		streak.material_override = material
		streak.position = Vector3(rng.randf_range(-8.7, 8.7), -0.022, -rng.randf_range(10.0, 540.0))
		streak.rotation.y = rng.randf_range(-0.10, 0.10)
		streak.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(streak)

func _process(_delta: float) -> void:
	_update_drift_camera(_delta)
	if game == null or menu_root == null:
		return
	var original_menu_open: bool = game.get("main_menu_overlay") != null and game.main_menu_overlay.visible
	var garage_open: bool = game.get("garage_overlay") != null and game.garage_overlay.visible
	if original_menu_open:
		manual_hide = false
		game.main_menu_overlay.visible = false
	if garage_open:
		menu_root.visible = false
	elif original_menu_open:
		menu_root.visible = true
	elif not bool(game.get("race_started")) and not manual_hide and not bool(game.get("race_finished")):
		menu_root.visible = true
	else:
		menu_root.visible = false
	if menu_root.visible and not menu_camera_applied:
		_set_menu_camera(true)
	elif not menu_root.visible and menu_camera_applied:
		_set_menu_camera(false)

func _apply_night_race_look() -> void:
	# Sunset/cyberpunk blend inspired by the supplied Three.js reference:
	# warm amber horizon, deep plum shadows and JOPAN electric-cyan accents.
	if game.get("mat_asphalt") != null:
		game.mat_asphalt.roughness = 0.14
		game.mat_asphalt.metallic = 0.48
		game.mat_asphalt.albedo_color = Color(0.045, 0.038, 0.060)
	if game.get("mat_barrier") != null:
		game.mat_barrier.albedo_color = Color(0.075, 0.085, 0.14)
		game.mat_barrier.metallic = 0.62
	if game.get("world_sky_material") != null:
		game.world_sky_material.sky_top_color = Color(0.045, 0.055, 0.14)
		game.world_sky_material.sky_horizon_color = Color(0.98, 0.39, 0.19)
		game.world_sky_material.ground_bottom_color = Color(0.025, 0.018, 0.04)
		game.world_sky_material.ground_horizon_color = Color(0.30, 0.105, 0.15)
	if game.get("world_environment") != null and game.world_environment.environment != null:
		var env: Environment = game.world_environment.environment
		env.ambient_light_color = Color(0.52, 0.31, 0.34)
		env.ambient_light_energy = 0.86
		env.fog_enabled = true
		env.fog_light_color = Color(0.56, 0.22, 0.18)
		env.fog_density = 0.00155
		env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
		env.glow_enabled = true
		env.glow_intensity = 0.72
		env.glow_strength = 0.86
		env.glow_bloom = 0.12
		# Cinematic contrast without expensive screen-space effects.
		env.adjustment_enabled = true
		env.adjustment_brightness = 1.035
		env.adjustment_contrast = 1.16
		env.adjustment_saturation = 1.22
	if game.get("world_sun") != null:
		game.world_sun.light_color = Color(1.0, 0.48, 0.27)
		game.world_sun.light_energy = 1.05
		game.world_sun.shadow_enabled = true
		game.world_sun.rotation_degrees = Vector3(-18.0, -28.0, 0.0)

func _build_city_landmarks() -> void:
	var root: Node3D = game.get("race_environment_root")
	if root == null:
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = 72819
	var building_mats: Array[StandardMaterial3D] = []
	for c in [Color(0.035, 0.055, 0.12), Color(0.075, 0.085, 0.16), Color(0.11, 0.075, 0.14)]:
		building_mats.append(_material(c, 0.55, 0.3))
	var window_mat := _material(Color(0.12, 0.52, 0.82), 0.2, 0.25)
	window_mat.emission_enabled = true
	window_mat.emission = Color(0.06, 0.42, 1.0)
	window_mat.emission_energy_multiplier = 1.25
	var warm_window := _material(Color(1.0, 0.42, 0.14), 0.1, 0.3)
	warm_window.emission_enabled = true
	warm_window.emission = Color(1.0, 0.22, 0.06)
	warm_window.emission_energy_multiplier = 1.0
	for i in range(30):
		var side := -1.0 if i % 2 == 0 else 1.0
		var z := -float(i) * 19.0 - 24.0
		var width := rng.randf_range(7.0, 13.0)
		var height := rng.randf_range(18.0, 58.0)
		var depth := rng.randf_range(8.0, 15.0)
		var x := side * rng.randf_range(27.0, 52.0)
		_add_box(root, Vector3(width, height, depth), Vector3(x, height * 0.5 - 0.3, z), building_mats[i % building_mats.size()])
		for floor_index in range(int(height / 4.5)):
			var wy := 2.0 + float(floor_index) * 4.5
			for face_side in [-1.0, 1.0]:
				_add_box(root, Vector3(0.12, 1.25, 1.8), Vector3(x + face_side * (width * 0.5 + 0.07), wy, z), window_mat if (i + floor_index) % 4 != 0 else warm_window)
	# A tall landmark tower creates the Riyadh-inspired skyline silhouette.
	_add_box(root, Vector3(8.0, 72.0, 8.0), Vector3(48.0, 35.7, -138.0), _material(Color(0.025, 0.09, 0.18), 0.82, 0.16))
	_add_box(root, Vector3(3.2, 14.0, 3.2), Vector3(48.0, 78.0, -138.0), window_mat)
	# Ferris wheel silhouette with neon pink rim and spokes.
	var wheel_root := Node3D.new()
	wheel_root.position = Vector3(-43.0, 13.0, -168.0)
	root.add_child(wheel_root)
	var wheel_mat := _material(Color(0.95, 0.16, 0.52), 0.4, 0.2)
	wheel_mat.emission_enabled = true
	wheel_mat.emission = Color(1.0, 0.035, 0.34)
	wheel_mat.emission_energy_multiplier = 2.1
	var rim := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.88
	torus.outer_radius = 1.0
	rim.mesh = torus
	rim.scale = Vector3(10.5, 10.5, 1.0)
	rim.rotation_degrees.x = 90.0
	rim.material_override = wheel_mat
	wheel_root.add_child(rim)
	var hub := _add_box(wheel_root, Vector3(1.2, 1.2, 1.2), Vector3.ZERO, wheel_mat)
	for spoke_index in range(12):
		var angle := TAU * float(spoke_index) / 12.0
		var spoke := _add_box(wheel_root, Vector3(0.12, 10.0, 0.12), Vector3(sin(angle) * 5.0, cos(angle) * 5.0, 0.0), wheel_mat)
		spoke.rotation_degrees.z = -rad_to_deg(angle)
		spoke.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for side in [-1.0, 1.0]:
		_add_box(root, Vector3(0.5, 7.0, 0.5), Vector3(-43.0 + side * 5.0, 3.5, -168.0), _material(Color(0.045, 0.06, 0.12), 0.6, 0.3))
	# Small warm skyline beacons; keep actual dynamic lights limited for mobile.
	for i in range(6):
		var beacon := OmniLight3D.new()
		beacon.position = Vector3(-35.0 + float(i) * 14.0, 13.0 + float(i % 3) * 3.0, -110.0 - float(i) * 27.0)
		beacon.light_color = Color(1.0, 0.24, 0.12) if i % 2 == 0 else Color(0.10, 0.48, 1.0)
		beacon.light_energy = 0.65
		beacon.omni_range = 18.0
		beacon.shadow_enabled = false
		root.add_child(beacon)

func _apply_signature_car_finish() -> void:
	var visual: Node3D = game.get("car_visual")
	if visual == null:
		return
	_recolor_vehicle(visual, true)
	var stripe_mat := _material(Color(0.012, 0.018, 0.032), 0.72, 0.18)
	_add_box(visual, Vector3(0.20, 0.035, 1.95), Vector3(-0.25, 1.025, -1.43), stripe_mat)
	_add_box(visual, Vector3(0.20, 0.035, 1.95), Vector3(0.25, 1.025, -1.43), stripe_mat)
	var rear_wing := _add_box(visual, Vector3(2.05, 0.10, 0.34), Vector3(0.0, 1.63, 1.72), stripe_mat)
	rear_wing.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if game.get("rivals") != null:
		for index in range(game.rivals.size()):
			if index == 0:
				_recolor_vehicle(game.rivals[index], false, Color(0.025, 0.30, 0.95))
			elif index == 1:
				_recolor_vehicle(game.rivals[index], false, Color(1.0, 0.62, 0.035))

func _build_gt_aero_details() -> void:
	# Add lightweight GT race aero details around the imported vehicle model.
	# The source GLB remains the primary car mesh; these are not a replacement box car.
	var visual: Node3D = game.get("car_visual")
	if visual == null:
		return
	var carbon := _material(Color(0.012, 0.018, 0.028), 0.78, 0.24)
	var cyan := _material(Color(0.12, 0.78, 1.0), 0.42, 0.18)
	cyan.emission_enabled = true
	cyan.emission = Color(0.02, 0.52, 1.0)
	cyan.emission_energy_multiplier = 1.55
	var red_led := _material(Color(0.95, 0.025, 0.045), 0.35, 0.2)
	red_led.emission_enabled = true
	red_led.emission = Color(1.0, 0.012, 0.025)
	red_led.emission_energy_multiplier = 1.7

	# Front splitter, corner canards and cool-white signature LED strips.
	var splitter := _add_box(visual, Vector3(2.18, 0.075, 0.38), Vector3(0.0, 0.39, -2.18), carbon)
	splitter.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for side in [-1.0, 1.0]:
		var canard := _add_box(visual, Vector3(0.46, 0.055, 0.25), Vector3(side * 0.92, 0.48, -1.91), carbon)
		canard.rotation.y = side * -0.16
		var headlight := _add_box(visual, Vector3(0.34, 0.065, 0.045), Vector3(side * 0.70, 0.91, -2.105), cyan)
		headlight.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var skirt := _add_box(visual, Vector3(0.075, 0.12, 2.35), Vector3(side * 1.04, 0.39, 0.10), carbon)
		skirt.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	# Rear diffuser fins and a slim continuous brake-light signature.
	for x in [-0.48, -0.16, 0.16, 0.48]:
		var fin := _add_box(visual, Vector3(0.055, 0.18, 0.34), Vector3(x, 0.34, 2.08), carbon)
		fin.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var rear_led := _add_box(visual, Vector3(1.05, 0.055, 0.045), Vector3(0.0, 0.70, 1.76), red_led)
	rear_led.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Wing supports visually connect the aerofoil to the rear deck.
	for side in [-1.0, 1.0]:
		var support := _add_box(visual, Vector3(0.075, 0.34, 0.09), Vector3(side * 0.66, 1.43, 1.67), carbon)
		support.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _recolor_vehicle(node: Node, player_car: bool, override_color: Color = Color(0.9, 0.1, 0.08)) -> void:
	for child in node.get_children():
		if child is MeshInstance3D:
			var mesh_instance := child as MeshInstance3D
			var source := mesh_instance.material_override as StandardMaterial3D
			if source != null:
				var c := source.albedo_color
				if maxf(c.r, maxf(c.g, c.b)) > 0.45 and (c.b > c.r * 1.15 or (not player_car and (c.r > 0.45 or c.g > 0.45 or c.b > 0.45))):
					var replacement := source.duplicate() as StandardMaterial3D
					replacement.albedo_color = Color(0.92, 0.025, 0.045) if player_car else override_color
					replacement.metallic = 0.82
					replacement.roughness = 0.16
					if player_car:
						replacement.emission_enabled = true
						replacement.emission = Color(0.16, 0.006, 0.012)
						replacement.emission_energy_multiplier = 0.22
					mesh_instance.material_override = replacement
		_recolor_vehicle(child, player_car, override_color)

func _build_menu() -> void:
	menu_layer = CanvasLayer.new()
	menu_layer.layer = 30
	menu_layer.name = "JopanCinematicMenu"
	add_child(menu_layer)
	menu_root = Control.new()
	menu_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	menu_root.mouse_filter = Control.MOUSE_FILTER_STOP
	menu_layer.add_child(menu_root)

	# Cinematic dark overlay keeps the 3D city and red hero car visible.
	var shade := ColorRect.new()
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.color = Color(0.008, 0.012, 0.035, 0.17)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	menu_root.add_child(shade)

	# Main title block, aligned to the upper-left like the supplied reference.
	var brand := _label("جوبان", 78, Color(0.97, 0.98, 1.0), HORIZONTAL_ALIGNMENT_LEFT)
	brand.position = Vector2(42.0, 30.0)
	brand.size = Vector2(650.0, 92.0)
	brand.add_theme_font_size_override("font_size", 78)
	menu_root.add_child(brand)
	var racing := _label("للسباقات", 66, Color(1.0, 0.025, 0.065), HORIZONTAL_ALIGNMENT_LEFT)
	racing.position = Vector2(230.0, 105.0)
	racing.size = Vector2(430.0, 78.0)
	menu_root.add_child(racing)
	var speed_line := ColorRect.new()
	speed_line.position = Vector2(42.0, 188.0)
	speed_line.size = Vector2(610.0, 7.0)
	speed_line.color = Color(0.92, 0.025, 0.055, 0.96)
	menu_root.add_child(speed_line)
	var tagline := _label("عِش السرعة", 27, Color(1.0, 0.94, 0.94), HORIZONTAL_ALIGNMENT_LEFT)
	tagline.position = Vector2(48.0, 205.0)
	tagline.size = Vector2(470.0, 46.0)
	menu_root.add_child(tagline)

	# JOPAN LABS identity at the upper-right.
	var labs := _label("جوبان\nلابز للذكاء الاصطناعي", 23, Color(0.97, 0.98, 1.0), HORIZONTAL_ALIGNMENT_RIGHT)
	labs.anchor_left = 0.84
	labs.anchor_right = 0.98
	labs.anchor_top = 0.035
	labs.anchor_bottom = 0.16
	labs.add_theme_font_size_override("font_size", 23)
	menu_root.add_child(labs)
	var brand_note := _label("جوبان للسباقات   •   العب  /  تسابق  /  انتصر", 16, Color(0.92, 0.95, 1.0), HORIZONTAL_ALIGNMENT_LEFT)
	brand_note.position = Vector2(42.0, -54.0)
	brand_note.anchor_top = 1.0
	brand_note.anchor_bottom = 1.0
	brand_note.size = Vector2(480.0, 32.0)
	menu_root.add_child(brand_note)

	# Sound toggle in the upper-left corner.
	var sound := _menu_button("◖))", false)
	sound.position = Vector2(24.0, 22.0)
	sound.size = Vector2(74.0, 62.0)
	sound.custom_minimum_size = Vector2(74.0, 62.0)
	sound.add_theme_font_size_override("font_size", 25)
	menu_root.add_child(sound)
	sound.pressed.connect(_toggle_menu_sound)

	# Right-side Arabic menu, matching the reference order and hierarchy.
	var menu_box := VBoxContainer.new()
	menu_box.anchor_left = 0.735
	menu_box.anchor_right = 0.975
	menu_box.anchor_top = 0.515
	menu_box.anchor_bottom = 0.955
	menu_box.add_theme_constant_override("separation", 10)
	menu_root.add_child(menu_box)
	var start := _menu_button("▶   ابدأ اللعبة", true)
	menu_box.add_child(start)
	start.pressed.connect(_start_race)
	var settings := _menu_button("⚙   الإعدادات", false)
	menu_box.add_child(settings)
	settings.pressed.connect(_show_settings)
	var achievements := _menu_button("🏆   الإنجازات", false)
	menu_box.add_child(achievements)
	achievements.pressed.connect(_show_achievements)
	var instructions := _menu_button("🎮   تعليمات", false)
	menu_box.add_child(instructions)
	instructions.pressed.connect(_show_instructions)
	var exit := _menu_button("⇥   خروج", false)
	menu_box.add_child(exit)
	exit.pressed.connect(_exit_game)

	info_panel = PanelContainer.new()
	info_panel.visible = false
	info_panel.anchor_left = 0.28
	info_panel.anchor_right = 0.70
	info_panel.anchor_top = 0.28
	info_panel.anchor_bottom = 0.75
	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = Color(0.012, 0.035, 0.085, 0.97)
	panel_style.border_color = Color(1.0, 0.12, 0.16, 0.98)
	panel_style.set_border_width_all(2)
	panel_style.set_corner_radius_all(18)
	panel_style.content_margin_left = 24.0
	panel_style.content_margin_right = 24.0
	panel_style.content_margin_top = 20.0
	panel_style.content_margin_bottom = 20.0
	info_panel.add_theme_stylebox_override("panel", panel_style)
	menu_root.add_child(info_panel)
	var info_box := VBoxContainer.new()
	info_box.add_theme_constant_override("separation", 14)
	info_panel.add_child(info_box)
	info_text = _label("", 22, Color(0.95, 0.97, 1.0), HORIZONTAL_ALIGNMENT_CENTER)
	info_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info_text.size_flags_vertical = Control.SIZE_EXPAND_FILL
	info_box.add_child(info_text)
	var close := _menu_button("إغلاق", false)
	info_box.add_child(close)
	close.pressed.connect(func(): info_panel.visible = false)

func _toggle_menu_sound() -> void:
	var bus := AudioServer.get_bus_index("Master")
	if bus >= 0:
		AudioServer.set_bus_mute(bus, not AudioServer.is_bus_mute(bus))

func _menu_button(caption: String, primary: bool) -> Button:
	var button := Button.new()
	button.text = caption
	button.custom_minimum_size = Vector2(0.0, 66.0 if primary else 58.0)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.add_theme_font_size_override("font_size", 23 if primary else 19)
	button.add_theme_color_override("font_color", Color.WHITE)
	button.add_theme_color_override("font_hover_color", Color.WHITE)
	var normal := StyleBoxFlat.new()
	normal.bg_color = Color(0.70, 0.012, 0.045, 0.96) if primary else Color(0.012, 0.035, 0.09, 0.94)
	normal.border_color = Color(1.0, 0.22, 0.25, 1.0) if primary else Color(0.26, 0.60, 0.86, 0.92)
	normal.set_border_width_all(2)
	normal.set_corner_radius_all(18)
	normal.content_margin_left = 18.0
	normal.content_margin_right = 18.0
	normal.shadow_color = Color(0.85, 0.01, 0.04, 0.35)
	normal.shadow_size = 9
	button.add_theme_stylebox_override("normal", normal)
	var hover := normal.duplicate() as StyleBoxFlat
	hover.bg_color = Color(0.94, 0.025, 0.065, 1.0) if primary else Color(0.025, 0.09, 0.17, 1.0)
	button.add_theme_stylebox_override("hover", hover)
	button.add_theme_stylebox_override("pressed", hover)
	button.focus_mode = Control.FOCUS_NONE
	return button

func _label(caption: String, font_size: int, color: Color, alignment: int) -> Label:
	var label := Label.new()
	label.text = caption
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.horizontal_alignment = alignment
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.85))
	label.add_theme_constant_override("shadow_offset_x", 3)
	label.add_theme_constant_override("shadow_offset_y", 3)
	return label

func _show_settings() -> void:
	info_text.text = "الإعدادات\n\nالصوت: استخدم زر الصوت داخل اللعبة.\nالجودة: وضع التوافق مناسب للهواتف.\nالتحكم: لمس الشاشة أو لوحة المفاتيح."
	info_panel.visible = true

func _show_achievements() -> void:
	info_text.text = "الإنجازات\n\nالسباقات المكتملة: %d\nأفضل مركز: #%02d\nأفضل مسافة: %.0f متر\nالرصيد: %d" % [int(game.get("races_completed")), int(game.get("best_rank")), float(game.get("best_distance")), int(game.get("coins"))]
	info_panel.visible = true

func _show_instructions() -> void:
	info_text.text = "تعليمات السباق\n\n◀ / ▶  التوجيه\nانطلق  التسارع\nفرامل  إبطاء المركبة\nنيترو  سرعة إضافية\nانجراف  التفحيط\nاجتز نقاط التفتيش الثلاثة وكن في المركز الأول."
	info_panel.visible = true

func _start_race() -> void:
	manual_hide = true
	menu_root.visible = false
	if game.has_method("_start_race_from_menu"):
		game.call("_start_race_from_menu")

func _open_garage() -> void:
	manual_hide = true
	menu_root.visible = false
	if game.has_method("_open_garage"):
		game.call("_open_garage")

func _exit_game() -> void:
	info_text.text = "شكراً للعب JOPAN RACING\nيمكنك إغلاق علامة التبويب للعودة لاحقاً."
	info_panel.visible = true

func _set_menu_camera(enabled: bool) -> void:
	if game.get("camera_rig") == null or game.get("camera") == null or game.get("car") == null:
		return
	if enabled:
		game.camera_rig.position = Vector3(0.0, 3.1, -8.8)
		game.camera.position = Vector3(0.0, 0.95, -3.8)
		game.camera.look_at(game.car.global_position + Vector3(0.0, 0.8, 1.0), Vector3.UP)
	else:
		game.camera_rig.position = original_rig_position
		game.camera.position = original_camera_position
		game.call("_update_camera", 0.0)
	menu_camera_applied = enabled

func _material(color: Color, metallic: float = 0.0, roughness: float = 0.75) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.metallic = metallic
	material.roughness = roughness
	return material

func _add_box(parent: Node3D, dimensions: Vector3, position: Vector3, material: Material) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = dimensions
	instance.mesh = mesh
	instance.position = position
	instance.material_override = material
	parent.add_child(instance)
	return instance


# Drift Max Pro-inspired visual pass: trackside drift arena, premium lighting and speed camera.
func _build_drift_arena_details() -> void:
	var root: Node3D = game.get("race_environment_root")
	if root == null:
		return
	var dark := _material(Color(0.018, 0.025, 0.038), 0.68, 0.32)
	var concrete := _material(Color(0.16, 0.19, 0.23), 0.12, 0.88)
	var red := _material(Color(0.92, 0.025, 0.045), 0.35, 0.24)
	var white := _material(Color(0.88, 0.91, 0.95), 0.18, 0.34)
	var cyan := _material(Color(0.02, 0.66, 0.95), 0.38, 0.2)
	cyan.emission_enabled = true
	cyan.emission = Color(0.0, 0.42, 1.0)
	cyan.emission_energy_multiplier = 1.35
	var amber := _material(Color(1.0, 0.36, 0.055), 0.28, 0.25)
	amber.emission_enabled = true
	amber.emission = Color(1.0, 0.16, 0.025)
	amber.emission_energy_multiplier = 1.2

	# Trackside concrete walls with alternating motorsport panels.
	for side in [-1.0, 1.0]:
		for segment in range(24):
			var z := -float(segment) * 23.0 - 12.0
			var panel := _add_box(root, Vector3(0.12, 1.08, 9.5), Vector3(side * 11.86, 0.43, z), red if segment % 2 == 0 else white)
			panel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var top := _add_box(root, Vector3(0.18, 0.12, 9.5), Vector3(side * 11.86, 1.02, z), dark)
			top.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	# Illuminated drift-zone gantries and sponsor-style panels (original JOPAN branding).
	for gate_index in range(4):
		var z := -float(gate_index) * 128.0 - 46.0
		var frame := _add_box(root, Vector3(0.22, 7.0, 0.22), Vector3(-10.2, 3.45, z), dark)
		var frame_r := _add_box(root, Vector3(0.22, 7.0, 0.22), Vector3(10.2, 3.45, z), dark)
		var beam := _add_box(root, Vector3(20.6, 0.32, 0.35), Vector3(0.0, 6.8, z), dark)
		frame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		frame_r.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for side in [-1.0, 1.0]:
			var beacon := _add_box(root, Vector3(0.65, 0.22, 0.55), Vector3(side * 9.65, 6.55, z), cyan if gate_index % 2 == 0 else amber)
			beacon.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var sign := _add_box(root, Vector3(4.8, 0.72, 0.18), Vector3(0.0, 6.05, z - 0.22), dark)
		sign.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var logo_bar := _add_box(root, Vector3(3.2, 0.075, 0.22), Vector3(0.0, 6.05, z - 0.34), red)
		logo_bar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	# Compact grandstands and floodlights give the course a real drift-event atmosphere.
	for side in [-1.0, 1.0]:
		for stand_index in range(5):
			var z := -float(stand_index) * 92.0 - 62.0
			var x: float = float(side) * 18.0
			for tier in range(4):
				var seat := _add_box(root, Vector3(5.4, 0.42, 15.0), Vector3(x, 1.0 + float(tier) * 0.72, z + float(tier) * 1.8), concrete if tier % 2 == 0 else dark)
				seat.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var canopy := _add_box(root, Vector3(6.2, 0.18, 16.0), Vector3(x, 4.35, z + 2.2), red if stand_index % 2 == 0 else dark)
			canopy.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var pole := _add_box(root, Vector3(0.18, 9.0, 0.18), Vector3(side * 14.4, 4.5, z - 8.0), dark)
			pole.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var lamp := _add_box(root, Vector3(1.3, 0.22, 0.8), Vector3(side * 14.4, 8.95, z - 8.0), white)
			lamp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	# Rubber skid strips on the racing surface add layered drift texture without heavy decals.
	var rubber := _material(Color(0.012, 0.015, 0.021, 0.52), 0.0, 0.98)
	rubber.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var rng := RandomNumberGenerator.new()
	rng.seed = 311226
	for mark_index in range(72):
		var mark := MeshInstance3D.new()
		var plane := PlaneMesh.new()
		plane.size = Vector2(rng.randf_range(0.08, 0.18), rng.randf_range(2.8, 8.5))
		mark.mesh = plane
		mark.material_override = rubber
		mark.position = Vector3(rng.randf_range(-8.4, 8.4), 0.012, -rng.randf_range(8.0, 535.0))
		mark.rotation.y = rng.randf_range(-0.28, 0.28)
		mark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(mark)

	# Red/cyan light strips create a premium arcade drift presentation.
	for side in [-1.0, 1.0]:
		var strip := _add_box(root, Vector3(0.075, 0.08, 555.0), Vector3(side * 10.55, 0.10, -270.0), cyan if side < 0.0 else red)
		strip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _update_drift_camera(delta: float) -> void:
	if game == null or not is_instance_valid(game):
		return
	var cam: Camera3D = game.get("camera")
	var vehicle: CharacterBody3D = game.get("car")
	if cam == null or vehicle == null or not is_instance_valid(cam) or not is_instance_valid(vehicle):
		return
	var speed := float(game.get("speed_mps"))
	var drift_active := bool(game.get("drifting"))
	var speed_ratio := clampf(speed / 72.0, 0.0, 1.0)
	var target_fov := 76.0 + speed_ratio * 8.0 + (3.0 if drift_active else 0.0)
	cam.fov = lerpf(cam.fov, target_fov, clampf(delta * 2.8, 0.0, 1.0))
	var yaw_roll := clampf(-vehicle.rotation.y * 9.0, -5.0, 5.0) if drift_active else 0.0
	cam.rotation_degrees.z = lerpf(cam.rotation_degrees.z, yaw_roll, clampf(delta * 3.5, 0.0, 1.0))
