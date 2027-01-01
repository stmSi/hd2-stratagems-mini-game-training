extends SceneTree

# Run in an isolated Godot profile. This test exercises the real save/load path.
const DATA = preload("res://Src/Global.gd")
const CODES = {
	"MELTAGUN": "DLULLD",
	"APEX": "DLLUDL",
	"NOVA": "DLRDD",
	"STONE_BURNER": "DRUDD",
	"SHIELD_PIERCER": "DULRDU",
	"EAGLE_GAS_AIRSTRIKE": "URLR",
	"MAELSTROM": "LDRDLDULR",
	"CREMATOR": "DDRDUU",
	"GAS_MORTAR_SENTRY": "DURDL",
	"ORBITAL_ILLUMINATION_FLARE": "RRLL",
	"AQUIFER_DRILL": "LLLUDRDD",
	"BUZZARD_MINI_NUKE_STRIKE": "ULDDUU",
	"BUZZARD_NAPALM_BARRAGE": "ULLRDD",
	"BUZZARD_REARM": "ULDRUU",
	"EAGLE_FLY_BY": "UDDUUDDUU",
	"E_711_EXTRACTION_DRILL": "DDLLDD",
	"HIVE_BREAKER_DRILL": "LUDRDD",
	"ORBITAL_CONFETTI": "RDDUUDDUU",
	"PORTABLE_COMMS_RELAY": "UUDDLLD",
	"REINFORCEMENT_PODS": "LRUUU",
	"SSSD_DELIVERY_SHORT": "DDDUU",
	"SSSD_DELIVERY_LONG": "DDDDDUU",
	"TACTICAL_VIDEO_CAMERA": "RDDULLU",
	"TECTONIC_DRILL": "UDUDUD",
}
const KEYS = {"D": KEY_DOWN, "L": KEY_LEFT, "U": KEY_UP, "R": KEY_RIGHT}


func _initialize() -> void:
	var test_root := OS.get_environment("HD2_TEST_ROOT").replace("\\", "/")
	if test_root.is_empty() or not OS.get_user_data_dir().begins_with(test_root + "/"):
		push_error("Use script/tests/run.py to isolate the test profile.")
		quit(1)
		return
	if FileAccess.file_exists(DATA.PRACTICE_CONFIG_PATH) or FileAccess.file_exists(DATA.CUSTOM_STRATAGEMS_PATH):
		push_error("Run with an empty test profile.")
		quit(1)
		return
	run.call_deferred()


func run() -> void:
	var main = load(DATA.MAIN_SCENE_PATH).instantiate()
	root.add_child(main)
	current_scene = main
	await process_frame
	main._open_stats()
	var empty = main.get_child(-1)
	assert(empty.records.is_empty())
	empty._close()
	await process_frame
	assert(main.page_margin.visible)
	var total := DATA.STRATAGEMS.size()
	print("Built-in stratagems: ", total)
	assert(main.visible_strat_ids.size() == total)
	main._on_search_text_changed("Buzzard")
	assert(main.visible_strat_ids == ["BUZZARD_MINI_NUKE_STRIKE", "BUZZARD_NAPALM_BARRAGE", "BUZZARD_REARM"])
	main._on_search_text_changed("SSSD")
	assert(main.visible_strat_ids == ["SSSD_DELIVERY_LONG", "SSSD_DELIVERY_SHORT"])
	main._on_search_text_changed("Start Upload")
	assert(main.visible_strat_ids == ["START_UPLOAD"])
	main._on_search_text_changed("")
	for strat in DATA.STRATAGEMS.values():
		assert(strat.icon is Texture2D and not strat.sequence.is_empty())
	main._on_strat_icon_pressed("REINFORCE")
	main._on_search_text_changed("Meltagun")
	await process_frame
	var icon = main.list_of_strats.get_child(1).get_child(0)
	icon.mouse_entered.emit()
	assert(icon.tooltip_instance.warbond_name.text == "Castellan's Creed")
	icon.mouse_exited.emit()
	main._on_search_text_changed("")
	main.warbond_filter.select(1)
	main.warbond_filter.item_selected.emit(1)
	assert(main.visible_strat_ids.size() == 36 and main.warbonds.size() == 17)
	for i in range(3, main.warbond_filter.item_count):
		main.warbond_filter.select(i)
		main.warbond_filter.item_selected.emit(i)
		assert(not main.visible_strat_ids.is_empty())
		for id in main.visible_strat_ids:
			assert(DATA.get_stratagem(id).warbond == main.warbond_filter.text)
		await process_frame
	var scope: int = main.warbonds.find("Scope of Authority") + 3
	main.warbond_filter.select(scope)
	main.warbond_filter.item_selected.emit(scope)
	assert(main.visible_strat_ids == ["APEX", "NOVA"])
	main._on_search_text_changed(" LAS-44 ")
	assert(main.visible_strat_ids == ["NOVA"])
	main.queue_matches.pressed.emit()
	assert(main.queue_matches.disabled)
	main._on_search_text_changed("")
	main.queue_matches.pressed.emit()
	assert(main.user_strat_list == ["REINFORCE", "NOVA", "APEX"])
	main._on_search_text_changed("Meltagun")
	assert(main.visible_strat_ids.is_empty() and main.queue_matches.disabled)
	main.search_clear_btn.pressed.emit()
	assert(main.visible_strat_ids.size() == total)
	main._on_search_text_changed("Castellan’s Creed")
	assert(main.visible_strat_ids == ["MELTAGUN"])
	main._on_search_text_changed("Helldrivers")
	assert(main.visible_strat_ids.size() == 3)
	assert(DATA.load_practice_config().selected_strat_ids == main.user_strat_list)
	main._on_search_text_changed("")
	main.queue_matches.pressed.emit()
	assert(main.user_strat_list.size() == total)
	main._on_clear_saved_pressed()
	main.user_strat_list.assign(CODES.keys())
	main._queue_changed()
	main.train_btn.pressed.emit()
	await scene_changed
	var train = current_scene
	for id in CODES:
		assert(train.current_strat_id == id)
		for direction in CODES[id]:
			var event := InputEventKey.new()
			event.keycode = KEYS[direction]
			event.pressed = true
			train._input(event)
		await create_timer(0.5).timeout
		assert(DATA.load_practice_config().practice_stats[id].successful == 1)
	assert(train.current_strat_id == "MELTAGUN")
	assert(train.streak == CODES.size() and train.best_streak == CODES.size())
	train._handle_input_arrow(DATA.ARROW.UP)
	await create_timer(0.3).timeout
	assert(train.streak == 0 and train.best_streak == CODES.size())
	assert(train.sequence_progress.value == 0 and not train.input_locked)
	train._open_stats()
	var stats = train.get_child(-1)
	assert(stats.records[0].id == "MELTAGUN")
	var values = stats.totals(stats.records)
	var expected_accuracy := "%.0f%%" % (100.0 * CODES.size() / (CODES.size() + 1))
	assert(values.slice(0, 3) == [expected_accuracy, str(CODES.size()), "1"])
	var before: int = train.attempt_started_at_msec
	await create_timer(0.1).timeout
	for i in stats.sort_by.item_count:
		stats._sort_records(i)
	stats._close()
	assert(train.attempt_started_at_msec > before and train.page_margin.visible)
	await process_frame
	# Let the last sound finish before Godot frees its audio resources.
	if train.fail_sfx.playing:
		await train.fail_sfx.finished
	await process_frame
	print("PASS: Warbonds, search, queue, persistence, rotation, streaks and stats")
	quit()
