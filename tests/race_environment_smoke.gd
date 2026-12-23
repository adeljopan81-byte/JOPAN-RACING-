extends SceneTree

const GAME_SCRIPT: Script = preload("res://scripts/game.gd")

func _initialize() -> void:
	call_deferred("_start_environment_checks")

func _start_environment_checks() -> void:
	var watchdog := create_timer(15.0)
	watchdog.timeout.connect(_on_watchdog_timeout)
	_run_environment_checks()

func _run_environment_checks() -> void:
	print("RACE_ENVIRONMENT_SMOKE_TEST: START")
	# Isolate the atmosphere system so CI checks it quickly without generating the full track.
	var game: Variant = Node3D.new()
	game.set_script(GAME_SCRIPT)
	game._setup_world()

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
	if game.world_environment != shared_environment or game.world_sun != shared_sun or game.world_sky_material != shared_sky:
		_fail("World atmosphere nodes were recreated while switching palettes.")
		return
	if shared_environment.environment != original_environment:
		_fail("Environment resource changed unexpectedly while switching palettes.")
		return

	print("RACE_ENVIRONMENT_SMOKE_TEST: PASS")
	print("Three distinct sky palettes and fog densities verified; world nodes reused.")
	quit(0)

func _fail(message: String) -> void:
	push_error("RACE_ENVIRONMENT_SMOKE_TEST: FAIL — " + message)
	quit(1)

func _on_watchdog_timeout() -> void:
	push_error("RACE_ENVIRONMENT_SMOKE_TEST: TIMEOUT — atmosphere test exceeded 15 seconds.")
	quit(1)
