extends SceneTree

const GAME_SCRIPT: Script = preload("res://scripts/game.gd")

func _initialize() -> void:
	call_deferred("_start_environment_checks")

func _start_environment_checks() -> void:
	var watchdog := create_timer(30.0)
	watchdog.timeout.connect(_on_watchdog_timeout)
	_run_environment_checks()

func _run_environment_checks() -> void:
	print("RACE_ENVIRONMENT_SMOKE_TEST: START")
	var game: Variant = Node3D.new()
	game.set_script(GAME_SCRIPT)
	game._setup_materials()
	game._setup_world()
	game._create_race_environment()
	game._build_track()

	var shared_environment: WorldEnvironment = game.world_environment
	var shared_sun: DirectionalLight3D = game.world_sun
	var shared_sky: ProceduralSkyMaterial = game.world_sky_material
	var original_environment: Environment = shared_environment.environment
	var seen_horizons: Array[Color] = []
	var seen_fog_densities: Array[float] = []

	for event_index in range(3):
		game.selected_race_event = event_index
		game._update_world_atmosphere()
		seen_horizons.append(shared_sky.sky_horizon_color)
		seen_fog_densities.append(original_environment.fog_density)
		if not original_environment.fog_enabled or original_environment.fog_density <= 0.0:
			_fail("Atmospheric fog is not configured for event %d." % event_index)
			return

	if seen_horizons[0] == seen_horizons[1] or seen_horizons[1] == seen_horizons[2] or seen_horizons[0] == seen_horizons[2]:
		_fail("The three circuits do not have distinct sky horizon palettes.")
		return
	if seen_fog_densities[0] == seen_fog_densities[1] or seen_fog_densities[1] == seen_fog_densities[2] or seen_fog_densities[0] == seen_fog_densities[2]:
		_fail("The three circuits do not have distinct fog densities.")
		return

	var previous_root: Node3D = game.race_environment_root
	game._select_race_event(2)
	if game.selected_race_event != 2:
		_fail("Elite/mountain event selection did not persist.")
		return
	if game.world_environment != shared_environment or game.world_sun != shared_sun or game.world_sky_material != shared_sky:
		_fail("World atmosphere nodes were recreated during event switch.")
		return
	if shared_environment.environment != original_environment:
		_fail("Environment resource changed unexpectedly during event switch.")
		return
	if not is_instance_valid(game.race_environment_root) or game.race_environment_root.get_parent() != game:
		_fail("New race environment root is missing or detached.")
		return
	if is_instance_valid(previous_root) and not previous_root.is_queued_for_deletion():
		_fail("Previous race environment was not queued for deletion.")
		return
	if previous_root.get_parent() != null:
		_fail("Previous race environment is still attached to the game.")
		return
	if game.race_environment_root.get_child_count() < 100:
		_fail("Mountain scenery build appears incomplete (%d nodes)." % game.race_environment_root.get_child_count())
		return

	var world_environment_count := 0
	var sun_count := 0
	for child in game.get_children():
		if child is WorldEnvironment:
			world_environment_count += 1
		if child is DirectionalLight3D and child.name == "RaceSun":
			sun_count += 1
	if world_environment_count != 1 or sun_count != 1:
		_fail("Duplicate world lighting nodes detected after event switch.")
		return

	print("RACE_ENVIRONMENT_SMOKE_TEST: PASS")
	print("Three palettes/fog settings and desert-to-mountain scenery replacement verified.")
	quit(0)

func _fail(message: String) -> void:
	push_error("RACE_ENVIRONMENT_SMOKE_TEST: FAIL — " + message)
	quit(1)

func _on_watchdog_timeout() -> void:
	push_error("RACE_ENVIRONMENT_SMOKE_TEST: TIMEOUT — environment test exceeded 30 seconds.")
	quit(1)
