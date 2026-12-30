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
		if model == null or model.get_child_count() < 8:
			_fail("Vehicle model %d did not build enough visible parts." % class_index)
			return
		if absf(game._get_vehicle_speed_multiplier() - expected_multipliers[class_index]) > 0.001:
			_fail("Vehicle class %d speed tuning is incorrect." % class_index)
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

	if game.vehicle_class != 3 or not game.formula_one_mode == false:
		_fail("Aircraft class selection did not persist.")
		return
	if game.race_mode_button == null or not game.race_mode_button.text.contains("AIR RACE"):
		_fail("Aircraft class selector label did not update.")
		return

	print("VEHICLE_CLASS_SMOKE_TEST: PASS")
	print("GT, Formula 1, superbike and aircraft models, selection, and speed profiles verified.")
	quit(0)

func _fail(message: String) -> void:
	push_error("VEHICLE_CLASS_SMOKE_TEST: FAIL — " + message)
	quit(1)
