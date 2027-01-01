extends SceneTree

func _initialize() -> void:
	call_deferred("_run_transform_test")

func _run_transform_test() -> void:
	print("ROBOT_TRANSFORM_TEST: START")
	var packed_scene: PackedScene = load("res://scenes/main.tscn")
	if packed_scene == null:
		_fail("Main scene could not be loaded.")
		return
	var game: Node = packed_scene.instantiate()
	root.add_child(game)
	await process_frame

	if not ("robot_visual" in game) or not ("car_visual" in game):
		_fail("Player vehicle or robot visual was not created.")
		return
	if game.robot_visual == null or game.car_visual == null:
		_fail("Player robot/car visual reference is null.")
		return
	if game.transform_button == null or game.status_label == null:
		_fail("Transform button or status label is missing.")
		return
	if game.robot_mode or not game.car_visual.visible or game.robot_visual.visible:
		_fail("Initial vehicle form visibility is incorrect.")
		return
	if not game.transform_button.text.contains("تحوّل"):
		_fail("Initial transform button label is incorrect.")
		return

	game._toggle_robot_form()
	if not game.robot_mode or game.car_visual.visible or not game.robot_visual.visible:
		_fail("Transform action did not switch visibility to robot form.")
		return
	if not game.transform_button.text.contains("العودة إلى السيارة"):
		_fail("Robot form button label did not update.")
		return
	if not game.status_label.text.contains("وضع الروبوت"):
		_fail("Robot activation status did not update.")
		return

	game._toggle_robot_form()
	if game.robot_mode or not game.car_visual.visible or game.robot_visual.visible:
		_fail("Return action did not restore vehicle form.")
		return
	if not game.transform_button.text.contains("TRANSFORM"):
		_fail("Vehicle form button label did not restore.")
		return
	if not game.status_label.text.contains("وضع المركبة"):
		_fail("Vehicle restoration status did not update.")
		return

	print("ROBOT_TRANSFORM_TEST: PASS")
	print("Robot activation and vehicle restoration verified in the instantiated main scene.")
	quit(0)

func _fail(message: String) -> void:
	push_error("ROBOT_TRANSFORM_TEST: FAIL — " + message)
	quit(1)
