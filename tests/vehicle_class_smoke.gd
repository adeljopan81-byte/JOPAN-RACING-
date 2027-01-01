extends SceneTree

func _initialize() -> void:
	call_deferred("_run_vehicle_class_test")

func _run_vehicle_class_test() -> void:
	print("VEHICLE_CLASS_SMOKE_TEST: START")
	var packed_scene: PackedScene = load("res://scenes/main.tscn")
	if packed_scene == null:
		_fail("Main scene could not be loaded.")
		return
	var game: Node = packed_scene.instantiate()
	root.add_child(game)
	await process_frame

	var expected_names: Array[String] = ["SUPERCAR GT", "FORMULA 1", "SUPERBIKE", "AIR RACE"]
	var expected_multipliers: Array[float] = [1.0, 1.35, 1.18, 1.62]
	for class_index in range(4):
		if game.vehicle_class != class_index:
			_fail("Vehicle class index mismatch at %d." % class_index)
			return
		var model: Node = game.car_visual.get_node_or_null("VehicleModel")
		if model == null:
			_fail("Vehicle model %d was not created." % class_index)
			return
		if class_index == 0:
			var realistic_car: Node3D = model.get_node_or_null("JOPAN_Realistic_GT") as Node3D
			if realistic_car == null or realistic_car.find_child("Body", true, false) == null:
				_fail("GT class did not load the textured realistic GLB body.")
				return
			for wheel_name in ["FrontLeftSteer", "FrontRightSteer", "RearLeftWheel", "RearRightWheel"]:
				if realistic_car.find_child(wheel_name, true, false) == null:
					_fail("Realistic GT model is missing wheel node: " + wheel_name)
					return
			if game.wheel_assemblies.size() != 4:
				_fail("Realistic GT wheels were not registered for steering and rotation.")
				return
		elif model.get_child_count() < 8:
			_fail("Vehicle model %d did not build enough visible parts." % class_index)
			return
		if absf(game._get_vehicle_speed_multiplier() - expected_multipliers[class_index]) > 0.001:
			_fail("Vehicle class %d speed tuning is incorrect." % class_index)
			return
		if class_index == 2:
			if model.get_node_or_null("MotorcycleFrontFairing") == null:
				_fail("Superbike front fairing was not created.")
				return
			if model.get_node_or_null("MotorcycleWindscreen") == null:
				_fail("Superbike windscreen was not created.")
				return
			if model.get_node_or_null("MotorcycleRiderHelmet") == null or model.get_node_or_null("MotorcycleRiderTorso") == null:
				_fail("Superbike rider silhouette was not created.")
				return
			if model.get_node_or_null("MotorcycleExhaust") == null:
				_fail("Superbike exhaust detail was not created.")
				return
			var low_speed_lean: float = game._get_motorcycle_lean(1.0, 10.0)
			var high_speed_lean: float = game._get_motorcycle_lean(1.0, 80.0)
			var opposite_lean: float = game._get_motorcycle_lean(-1.0, 80.0)
			if low_speed_lean >= 0.0 or high_speed_lean >= 0.0 or opposite_lean <= 0.0:
				_fail("Superbike lean direction did not follow steering input.")
				return
			if absf(high_speed_lean) <= absf(low_speed_lean):
				_fail("Superbike lean did not increase with speed.")
				return
		if class_index == 3 and absf(game.car.position.y - 3.0) > 0.01:
			_fail("Aircraft did not enter its elevated flight position.")
			return
		if class_index < 3 and absf(game.car.position.y - 0.42) > 0.01:
			_fail("Ground vehicle did not return to track height.")
			return
		if class_index < 3:
			game._toggle_race_mode()
			await process_frame

	if game.vehicle_class != 3 or game.formula_one_mode:
		_fail("Aircraft class selection did not persist.")
		return
	if game.race_mode_button == null or not game.race_mode_button.text.contains("سباق الطائرات"):
		_fail("Aircraft class selector label did not update.")
		return
	if game.climb_button == null or game.dive_button == null or not game.climb_button.visible or not game.dive_button.visible:
		_fail("Aircraft climb and dive touch controls are not visible in air mode.")
		return
	game.flight_altitude = 3.0
	game._set_touch_action("climb", true)
	game._update_flight_altitude(2.0)
	game._set_touch_action("climb", false)
	if absf(game.flight_altitude - 9.0) > 0.01:
		_fail("Aircraft climb control did not respect the maximum altitude.")
		return
	game._set_touch_action("descend", true)
	game._update_flight_altitude(2.0)
	game._set_touch_action("descend", false)
	if absf(game.flight_altitude - 2.2) > 0.01:
		_fail("Aircraft dive control did not respect the minimum altitude.")
		return
	game._toggle_race_mode()
	if game.climb_button.visible or game.dive_button.visible:
		_fail("Aircraft-only controls remained visible in a ground vehicle mode.")
		return

	print("VEHICLE_CLASS_SMOKE_TEST: PASS")
	print("GT, Formula 1, superbike and aircraft models, selection, and speed profiles verified.")
	quit(0)

func _fail(message: String) -> void:
	push_error("VEHICLE_CLASS_SMOKE_TEST: FAIL — " + message)
	quit(1)
