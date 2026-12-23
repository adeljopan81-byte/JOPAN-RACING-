extends SceneTree

const MAIN_SCENE: PackedScene = preload("res://scenes/main.tscn")

func _initialize() -> void:
	call_deferred("_run_environment_checks")

func _run_environment_checks() -> void:
	var game := MAIN_SCENE.instantiate()
	root.add_child(game)
	await process_frame

	var shared_environment: WorldEnvironment = game.world_environment
	var shared_sun: DirectionalLight3D = game.world_sun
	var shared_sky: ProceduralSkyMaterial = game.world_sky_material
	var original_environment: Environment = shared_environment.environment
	var seen_horizons: Array[Color] = []
	var expected_scenery_counts: Array[int] = []

	for event_index in range(3):
		var previous_root: Node3D = game.race_environment_root
		game._select_race_event(event_index)
		await process_frame

		if game.selected_race_event != event_index:
			_fail("Race event selection did not persist for index %d." % event_index)
			return
		if game.world_environment != shared_environment or game.world_sun != shared_sun or game.world_sky_material != shared_sky:
			_fail("World atmosphere nodes were recreated during event switch %d." % event_index)
			return
		if shared_environment.environment != original_environment:
			_fail("Environment resource changed unexpectedly during event switch %d." % event_index)
			return
		if not is_instance_valid(game.race_environment_root) or game.race_environment_root.get_parent() != game:
			_fail("Race environment root is missing or detached for event %d." % event_index)
			return
		if is_instance_valid(previous_root):
			_fail("Previous race environment was not freed after switching to event %d." % event_index)
			return
		if not original_environment.fog_enabled or original_environment.fog_density <= 0.0:
			_fail("Atmospheric fog is not configured for event %d." % event_index)
			return

		var world_environment_count := 0
		var sun_count := 0
		for child in game.get_children():
			if child is WorldEnvironment:
				world_environment_count += 1
			if child is DirectionalLight3D and child.name == "RaceSun":
				sun_count += 1
		if world_environment_count != 1 or sun_count != 1:
			_fail("Duplicate world lighting nodes detected after event %d." % event_index)
			return

		seen_horizons.append(shared_sky.sky_horizon_color)
		expected_scenery_counts.append(game.race_environment_root.get_child_count())
		if expected_scenery_counts[event_index] < 100:
			_fail("Scenery build appears incomplete for event %d (%d nodes)." % [event_index, expected_scenery_counts[event_index]])
			return

	if seen_horizons[0] == seen_horizons[1] or seen_horizons[1] == seen_horizons[2] or seen_horizons[0] == seen_horizons[2]:
		_fail("The three circuits do not have distinct sky horizon palettes.")
		return

	print("RACE_ENVIRONMENT_SMOKE_TEST: PASS")
	print("Scenery child counts (desert/coast/mountain): ", expected_scenery_counts)
	print("WorldEnvironment, sun and sky material reused across all three events.")
	quit(0)

func _fail(message: String) -> void:
	push_error("RACE_ENVIRONMENT_SMOKE_TEST: FAIL — " + message)
	quit(1)
