extends Control

const UI = preload("res://Src/trainer_ui.gd")
const STATS = preload("res://Src/stats_view.gd")
@onready var sequence_progress: ProgressBar = %SequenceProgress
var streak := 0
var best_streak := 0
var progress_tween: Tween

const GLOBAL_DATA = preload("res://Src/Global.gd")
const SETTINGS_POPUP_SCENE = preload("res://Src/settings_popup.tscn")
const CORRECT_SFX_BASE_DB := -8.0
const FAIL_SFX_BASE_DB := -4.5
const SUCCESS_SFX_BASE_DB := -6.0
const TOUCH_BUTTON_BASE_SIZE := 72.0

@onready var back_btn: Button = %BackBtn
@onready var github_link_btn: LinkButton = %GithubLinkBtn
@onready var settings_btn: Button = %SettingsBtn
@onready var mode_label: Label = %ModeLabel
@onready var status_label: Label = %StatusLabel
@onready var hint_label: Label = %HintLabel
@onready var hold_state_label: Label = %HoldStateLabel
@onready var next_up_panel: PanelContainer = %NextUpPanel
@onready var next_strategem_icon: TextureRect = %NextStrategemIcon
@onready var next_strategem_name: Label = %NextStrategemName
@onready var strategem_box = %StrategemBox
@onready var stats_panel: PanelContainer = %StatsPanel
@onready var stats_label: Label = %StatsLabel
@onready var correct_sfx: AudioStreamPlayer = %CorrectSfx
@onready var fail_sfx: AudioStreamPlayer = %FailSfx
@onready var success_sfx: AudioStreamPlayer = %SuccessSfx
@onready var page_margin: MarginContainer = %MarginContainer
@onready var root_layout: VBoxContainer = %VBoxContainer
@onready var header: HBoxContainer = %Header
@onready var body: VBoxContainer = %Body
@onready var title_label: Label = %TitleLabel
@onready var training_area: BoxContainer = %TrainingArea
@onready var target_column: VBoxContainer = %TargetColumn
@onready var touch_controls: PanelContainer = %TouchControls
@onready var touch_row: BoxContainer = %TouchRow
@onready var touch_dpad: GridContainer = %TouchDPad
@onready var touch_hold_btn: Button = %TouchHoldBtn
@onready var touch_blank_left: Control = %TouchBlankLeft
@onready var touch_blank_right: Control = %TouchBlankRight
@onready var touch_up_btn: Button = %TouchUpBtn
@onready var touch_left_btn: Button = %TouchLeftBtn
@onready var touch_down_btn: Button = %TouchDownBtn
@onready var touch_right_btn: Button = %TouchRightBtn

var settings_popup: Control
var selected_strat_ids: Array[String] = []
var trainable_strat_ids: Array[String] = []
var next_strat_id := ""
var current_strat_id := ""
var current_sequence: Array = []
var randomize_mode := false
var audio_volume := GLOBAL_DATA.DEFAULT_AUDIO_VOLUME
var show_stratagem_arrows := GLOBAL_DATA.DEFAULT_SHOW_STRATAGEM_ARROWS
var require_holding := GLOBAL_DATA.DEFAULT_REQUIRE_HOLD
var touch_control_scale := GLOBAL_DATA.DEFAULT_TOUCH_CONTROL_SCALE
var hold_binding: Dictionary = GLOBAL_DATA.get_default_hold_binding()
var direction_bindings: Dictionary = GLOBAL_DATA.get_default_direction_bindings()
var controller_hold_binding: Dictionary = GLOBAL_DATA.get_default_controller_hold_binding()
var controller_direction_bindings: Dictionary = GLOBAL_DATA.get_default_controller_direction_bindings()
var practice_stats: Dictionary = {}
var sequence_index := 0
var queue_index := 0
var input_locked := false
var hold_feedback_active := false
var hold_state_base_scale := Vector2.ONE
var attempt_started_at_msec := 0
var rng := RandomNumberGenerator.new()
var compact_mode := false
var touch_layout := false
var touch_landscape := false
var touch_hold_active := false


func _ready() -> void:
	%StatsBtn.pressed.connect(_open_stats)
	theme = UI.make_theme()
	UI.heading(title_label, 42)
	UI.heading(mode_label, 21, UI.GOLD)
	UI.heading(status_label, 24, UI.SOFT)
	UI.heading(%StatsTitleLabel, 22, UI.GOLD)
	UI.heading(%NextUpLabel, 21, UI.SOFT)
	hint_label.add_theme_color_override("font_color", UI.SOFT)
	stats_label.add_theme_color_override("font_color", UI.SOFT)
	next_strategem_icon.custom_minimum_size = Vector2(40, 40)
	next_strategem_name.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	for panel in [next_up_panel, stats_panel, touch_controls]:
		panel.add_theme_stylebox_override("panel", UI.panel(Color("0c1929eb"), Color("344f69")))
	sequence_progress.add_theme_stylebox_override("background", UI.panel(Color("213951"), Color("213951"), 0, 2))
	sequence_progress.add_theme_stylebox_override("fill", UI.panel(Color.WHITE, Color.WHITE, 0, 2))
	rng.randomize()
	hold_state_base_scale = hold_state_label.scale
	stats_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	back_btn.focus_mode = Control.FOCUS_NONE
	back_btn.pressed.connect(_on_back_pressed)
	github_link_btn.pressed.connect(_on_github_link_pressed)
	settings_btn.pressed.connect(_on_settings_pressed)
	_load_config()
	_setup_settings_popup()
	_setup_touch_controls()
	_apply_responsive_layout(true)
	get_viewport().size_changed.connect(_on_viewport_size_changed)
	_configure_audio_players()
	_update_mode_label()
	_apply_show_arrows_setting()
	_update_controls_hint()
	_refresh_hold_feedback(true)
	if trainable_strat_ids.is_empty():
		strategem_box.visible = false
		next_up_panel.visible = false
		touch_controls.visible = false
		hold_state_label.visible = false
		stats_panel.visible = false
		sequence_progress.hide()
		status_label.text = "No trainable stratagems selected."
		hint_label.text = "Return to the main screen and add at least one stratagem."
		return

	strategem_box.visible = true
	next_up_panel.visible = true
	stats_panel.visible = not touch_layout
	_prime_training_rotation()


func _process(_delta: float) -> void:
	_refresh_hold_feedback()


func _input(event: InputEvent) -> void:
	if not page_margin.visible or (settings_popup and settings_popup.visible):
		return

	var joypad_device := -1
	if event is InputEventKey:
		var key_event := event as InputEventKey
		if not key_event.pressed or key_event.echo:
			return

		if key_event.keycode == KEY_ESCAPE:
			get_viewport().set_input_as_handled()
			_on_back_pressed()
			return
	elif event is InputEventJoypadButton:
		var joypad_event := event as InputEventJoypadButton
		if not joypad_event.pressed:
			return
		joypad_device = joypad_event.device
	else:
		return

	if input_locked or current_sequence.is_empty():
		return

	var input_arrow := -1
	if event is InputEventJoypadButton:
		input_arrow = GLOBAL_DATA.get_arrow_for_controller_event(event, controller_direction_bindings)
		if input_arrow == -1:
			return
		if require_holding and not GLOBAL_DATA.is_binding_pressed(controller_hold_binding, joypad_device):
			return
	else:
		input_arrow = GLOBAL_DATA.get_arrow_for_direction_event(event, direction_bindings)
		if input_arrow == -1:
			return
		if require_holding and not GLOBAL_DATA.is_binding_pressed(hold_binding):
			return

	get_viewport().set_input_as_handled()
	_handle_input_arrow(input_arrow)


func _setup_settings_popup() -> void:
	settings_popup = SETTINGS_POPUP_SCENE.instantiate()
	add_child(settings_popup)
	settings_popup.config_changed.connect(_on_settings_popup_config_changed)


func _setup_touch_controls() -> void:
	touch_up_btn.pressed.connect(_on_touch_direction_pressed.bind(GLOBAL_DATA.ARROW.UP))
	touch_left_btn.pressed.connect(_on_touch_direction_pressed.bind(GLOBAL_DATA.ARROW.LEFT))
	touch_down_btn.pressed.connect(_on_touch_direction_pressed.bind(GLOBAL_DATA.ARROW.DOWN))
	touch_right_btn.pressed.connect(_on_touch_direction_pressed.bind(GLOBAL_DATA.ARROW.RIGHT))
	touch_hold_btn.button_down.connect(_on_touch_hold_changed.bind(true))
	touch_hold_btn.button_up.connect(_on_touch_hold_changed.bind(false))


func _on_touch_direction_pressed(input_arrow: int) -> void:
	if not page_margin.visible or (settings_popup and settings_popup.visible):
		return
	if input_locked or current_sequence.is_empty():
		return
	if require_holding and not touch_hold_active:
		return
	_handle_input_arrow(input_arrow)


func _on_touch_hold_changed(active: bool) -> void:
	touch_hold_active = active
	_refresh_hold_feedback(true)


func _build_settings_config() -> Dictionary:
	return {
		"randomize_mode": randomize_mode,
		"audio_volume": audio_volume,
		"show_stratagem_arrows": show_stratagem_arrows,
		"require_holding": require_holding,
		"touch_control_scale": touch_control_scale,
		"hold_binding": hold_binding.duplicate(true),
		"direction_bindings": direction_bindings.duplicate(true),
		"controller_hold_binding": controller_hold_binding.duplicate(true),
		"controller_direction_bindings": controller_direction_bindings.duplicate(true),
	}


func _apply_settings_config(config: Dictionary) -> void:
	var previous_randomize_mode := randomize_mode
	randomize_mode = bool(config.get("randomize_mode", randomize_mode))
	audio_volume = clampf(float(config.get("audio_volume", audio_volume)), 0.0, 1.0)
	show_stratagem_arrows = bool(config.get("show_stratagem_arrows", show_stratagem_arrows))
	require_holding = bool(config.get("require_holding", require_holding))
	touch_control_scale = GLOBAL_DATA.sanitize_touch_control_scale(
		config.get("touch_control_scale", touch_control_scale)
	)
	hold_binding = GLOBAL_DATA.sanitize_input_binding(
		config.get("hold_binding", hold_binding),
		GLOBAL_DATA.get_default_hold_binding(),
		true,
		false
	)
	direction_bindings = GLOBAL_DATA.sanitize_direction_bindings(
		config.get("direction_bindings", direction_bindings)
	)
	controller_hold_binding = GLOBAL_DATA.sanitize_input_binding(
		config.get("controller_hold_binding", controller_hold_binding),
		GLOBAL_DATA.get_default_controller_hold_binding(),
		false,
		true
	)
	controller_direction_bindings = GLOBAL_DATA.sanitize_controller_direction_bindings(
		config.get("controller_direction_bindings", controller_direction_bindings)
	)
	_configure_audio_players()
	_update_mode_label()
	_apply_show_arrows_setting()
	_update_touch_hold_control()
	_apply_touch_control_size()
	_update_controls_hint()
	_refresh_hold_feedback(true)
	if previous_randomize_mode != randomize_mode:
		_refresh_rotation_preview()


func _refresh_rotation_preview() -> void:
	if trainable_strat_ids.is_empty():
		next_strat_id = ""
		_refresh_next_preview()
		return

	if current_strat_id.is_empty():
		current_strat_id = _draw_next_stratagem_id()

	if randomize_mode:
		next_strat_id = _draw_next_stratagem_id(current_strat_id)
	else:
		var current_index := trainable_strat_ids.find(current_strat_id)
		if current_index == -1:
			queue_index = 0
		else:
			queue_index = (current_index + 1) % trainable_strat_ids.size()
		next_strat_id = _draw_next_stratagem_id(current_strat_id)
	_refresh_next_preview()


func _load_config() -> void:
	var config := GLOBAL_DATA.load_practice_config()
	selected_strat_ids.clear()
	var loaded_strat_ids: Array = config["selected_strat_ids"]
	for strat_id in loaded_strat_ids:
		selected_strat_ids.append(str(strat_id))
	randomize_mode = config["randomize_mode"]
	audio_volume = config["audio_volume"]
	show_stratagem_arrows = config["show_stratagem_arrows"]
	require_holding = config["require_holding"]
	touch_control_scale = config["touch_control_scale"]
	hold_binding = config["hold_binding"]
	direction_bindings = config["direction_bindings"]
	controller_hold_binding = config["controller_hold_binding"]
	controller_direction_bindings = config["controller_direction_bindings"]
	practice_stats = config["practice_stats"]
	trainable_strat_ids = GLOBAL_DATA.get_trainable_strat_ids(selected_strat_ids)


func _configure_audio_players() -> void:
	correct_sfx.max_polyphony = 4
	fail_sfx.max_polyphony = 2
	success_sfx.max_polyphony = 2
	correct_sfx.volume_db = GLOBAL_DATA.scale_volume_db(CORRECT_SFX_BASE_DB, audio_volume)
	fail_sfx.volume_db = GLOBAL_DATA.scale_volume_db(FAIL_SFX_BASE_DB, audio_volume)
	success_sfx.volume_db = GLOBAL_DATA.scale_volume_db(SUCCESS_SFX_BASE_DB, audio_volume)


func _update_mode_label() -> void:
	if randomize_mode:
		mode_label.text = "RANDOMIZED"
	else:
		mode_label.text = "QUEUE ORDER"


func _handle_input_arrow(input_arrow: int) -> void:
	var expected_arrow = current_sequence[sequence_index]
	if input_arrow == expected_arrow:
		_play_correct_sfx()
		sequence_index += 1
		strategem_box.set_input_progress(sequence_index)
		strategem_box.pulse_arrow(sequence_index - 1, UI.MINT)
		_set_progress(sequence_index, UI.MINT)

		if sequence_index >= current_sequence.size():
			_complete_current_sequence()
		else:
			_update_progress_status()
	else:
		_fail_current_sequence()


func _complete_current_sequence() -> void:
	input_locked = true
	streak += 1
	best_streak = maxi(best_streak, streak)
	var elapsed := _get_current_attempt_elapsed_seconds()
	_record_attempt(true)
	_play_success_sfx()
	status_label.text = "CLEAR   /   %.2f s     +     %d IN A ROW" % [elapsed, streak]
	status_label.add_theme_color_override("font_color", UI.MINT)
	UI.pop(status_label)
	strategem_box.pulse_success()
	await get_tree().create_timer(0.45).timeout
	input_locked = false
	_advance_to_next_stratagem()


func _fail_current_sequence() -> void:
	input_locked = true
	streak = 0
	_record_attempt(false)
	_play_fail_sfx()
	status_label.text = "MISSED   /   TRY AGAIN"
	status_label.add_theme_color_override("font_color", UI.CORAL)
	_set_progress(sequence_index + 1, UI.CORAL)
	strategem_box.set_input_progress(sequence_index, sequence_index)
	strategem_box.pulse_arrow(sequence_index, Color(1.0, 0.45, 0.45, 1.0))
	strategem_box.flash_failure()
	await get_tree().create_timer(0.24).timeout
	sequence_index = 0
	attempt_started_at_msec = Time.get_ticks_msec()
	strategem_box.set_input_progress(sequence_index)
	_update_progress_status()
	_refresh_stats_display()
	input_locked = false


func _prime_training_rotation() -> void:
	current_strat_id = _draw_next_stratagem_id()
	next_strat_id = _draw_next_stratagem_id(current_strat_id)
	_apply_current_stratagem()


func _advance_to_next_stratagem() -> void:
	current_strat_id = next_strat_id
	if current_strat_id.is_empty():
		current_strat_id = _draw_next_stratagem_id()
	next_strat_id = _draw_next_stratagem_id(current_strat_id)
	_apply_current_stratagem()


func _apply_current_stratagem() -> void:
	if current_strat_id.is_empty():
		next_up_panel.visible = false
		sequence_progress.hide()
		status_label.text = "No trainable stratagems selected."
		return

	var strat: Dictionary = GLOBAL_DATA.get_stratagem(current_strat_id)
	current_sequence = strat["sequence"]
	sequence_index = 0
	strategem_box.set_strategem(current_strat_id, strat)
	strategem_box.set_input_progress(sequence_index)
	attempt_started_at_msec = Time.get_ticks_msec()
	_refresh_next_preview()
	_update_progress_status()
	_refresh_stats_display()


func _draw_next_stratagem_id(excluded_strat_id := "") -> String:
	if trainable_strat_ids.is_empty():
		return ""

	if randomize_mode:
		var candidates: Array[String] = trainable_strat_ids.duplicate()
		if candidates.size() > 1 and not excluded_strat_id.is_empty():
			candidates.erase(excluded_strat_id)
		return candidates[rng.randi_range(0, candidates.size() - 1)]

	var strat_id := trainable_strat_ids[queue_index % trainable_strat_ids.size()]
	queue_index += 1
	return strat_id


func _on_back_pressed() -> void:
	var err := get_tree().change_scene_to_file(GLOBAL_DATA.MAIN_SCENE_PATH)
	if err != OK:
		push_warning("Failed to return to main scene: %s" % err)


func _on_github_link_pressed() -> void:
	var err := OS.shell_open(GLOBAL_DATA.GITHUB_REPO_URL)
	if err != OK:
		push_warning("Failed to open GitHub link: %s" % err)


func _open_stats() -> void:
	if input_locked:
		return
	var paused_at := Time.get_ticks_msec()
	var stats := STATS.new()
	stats.queue_only = true
	stats.records = STATS.results(practice_stats, trainable_strat_ids)
	touch_hold_active = false
	page_margin.hide()
	add_child(stats)
	stats.closed.connect(func():
		attempt_started_at_msec += Time.get_ticks_msec() - paused_at
		page_margin.show()
	)


func _on_settings_pressed() -> void:
	if not settings_popup:
		return
	touch_hold_active = false
	_refresh_hold_feedback(true)
	settings_popup.open_with_config(_build_settings_config())


func _on_settings_popup_config_changed(config: Dictionary) -> void:
	_apply_settings_config(config)
	_save_user_config()


func _set_progress(steps: int, tint: Color) -> void:
	if progress_tween:
		progress_tween.kill()
	sequence_progress.max_value = current_sequence.size()
	sequence_progress.modulate = tint
	if steps == 0:
		sequence_progress.value = 0
		return
	progress_tween = create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	progress_tween.tween_property(sequence_progress, "value", float(steps), 0.085)


func _update_progress_status() -> void:
	if sequence_index == 0:
		_set_progress(0, Color.WHITE)
	status_label.add_theme_color_override("font_color", UI.SOFT)
	status_label.text = "%02d / %02d     •     STREAK  %d     •     BEST  %d" % [
		sequence_index, current_sequence.size(), streak, best_streak
	]


func _play_correct_sfx() -> void:
	correct_sfx.pitch_scale = 0.91 * pow(2.0, mini(sequence_index, 8) / 12.0)
	correct_sfx.play()


func _play_fail_sfx() -> void:
	fail_sfx.pitch_scale = rng.randf_range(0.96, 1.01)
	fail_sfx.play()


func _play_success_sfx() -> void:
	success_sfx.pitch_scale = rng.randf_range(0.99, 1.04)
	success_sfx.play()


func _apply_show_arrows_setting() -> void:
	strategem_box.set_show_sequence(show_stratagem_arrows)


func _update_controls_hint() -> void:
	if touch_layout:
		if require_holding:
			hint_label.text = "Hold INPUT with one finger, then tap the direction arrows."
		else:
			hint_label.text = "Tap the direction arrows to enter the sequence."
		return

	var hint_text := "Keyboard: %s  |  Controller: %s" % [
		GLOBAL_DATA.get_direction_binding_summary(direction_bindings),
		GLOBAL_DATA.get_controller_direction_binding_summary(controller_direction_bindings),
	]
	if require_holding:
		hint_text += "  |  Hold %s to input" % GLOBAL_DATA.get_hold_binding_summary(hold_binding, controller_hold_binding)
	hint_text += "  |  Esc to go back"
	hint_label.text = hint_text


func _refresh_hold_feedback(force := false) -> void:
	var should_show_feedback := require_holding and not trainable_strat_ids.is_empty()
	if not should_show_feedback:
		if force or hold_state_label.visible or hold_feedback_active:
			hold_feedback_active = false
			hold_state_label.visible = false
			hold_state_label.scale = hold_state_base_scale
			hold_state_label.self_modulate = Color.WHITE
		return

	var next_active := touch_hold_active or GLOBAL_DATA.is_hold_input_active(hold_binding, controller_hold_binding)
	if not force and next_active == hold_feedback_active:
		return

	hold_feedback_active = next_active
	hold_state_label.visible = true
	hold_state_label.scale = hold_state_base_scale
	if hold_feedback_active:
		hold_state_label.text = "Hold Active  |  Input Ready"
		hold_state_label.self_modulate = Color(0.72, 1.0, 0.8, 1.0)
		if not force:
			_pulse_hold_feedback()
	else:
		if touch_layout:
			hold_state_label.text = "Hold the gold INPUT button to enter directions"
		else:
			hold_state_label.text = "Hold %s to input" % GLOBAL_DATA.get_hold_binding_summary(hold_binding, controller_hold_binding)
		hold_state_label.self_modulate = Color(1.0, 0.88, 0.62, 0.92)


func _pulse_hold_feedback() -> void:
	strategem_box.pulse_hold_ready()
	var tween := create_tween()
	tween.set_parallel(false)
	tween.set_trans(Tween.TRANS_BACK)
	tween.set_ease(Tween.EASE_OUT)
	tween.tween_property(hold_state_label, "scale", hold_state_base_scale * 1.06, 0.08)
	tween.set_trans(Tween.TRANS_SINE)
	tween.tween_property(hold_state_label, "scale", hold_state_base_scale, 0.12)


func _save_user_config() -> void:
	var err := GLOBAL_DATA.save_practice_config(
		selected_strat_ids,
		randomize_mode,
		audio_volume,
		show_stratagem_arrows,
		require_holding,
		touch_control_scale,
		hold_binding,
		direction_bindings,
		controller_hold_binding,
		controller_direction_bindings,
		practice_stats
	)
	if err != OK:
		push_warning("Failed to save user config: %s" % err)


func _refresh_next_preview() -> void:
	if touch_layout:
		next_up_panel.visible = false
		return
	if next_strat_id.is_empty() or not GLOBAL_DATA.has_stratagem(next_strat_id):
		next_up_panel.visible = false
		return

	var next_strat: Dictionary = GLOBAL_DATA.get_stratagem(next_strat_id)
	next_up_panel.visible = true
	next_strategem_icon.texture = next_strat["icon"]
	if trainable_strat_ids.size() == 1:
		next_strategem_name.text = "%s (Repeat)" % next_strat["name"]
	else:
		next_strategem_name.text = next_strat["name"]


func _record_attempt(success: bool) -> void:
	if current_strat_id.is_empty():
		return

	var entry := _get_practice_stat_entry(current_strat_id)
	if success:
		entry["successful"] = int(entry.get("successful", 0)) + 1
		entry["total_success_time"] = float(entry.get("total_success_time", 0.0)) + _get_current_attempt_elapsed_seconds()
	else:
		entry["unsuccessful"] = int(entry.get("unsuccessful", 0)) + 1

	practice_stats[current_strat_id] = entry
	_save_user_config()
	_refresh_stats_display()


func _get_practice_stat_entry(strat_id: String) -> Dictionary:
	if practice_stats.has(strat_id) and practice_stats[strat_id] is Dictionary:
		return (practice_stats[strat_id] as Dictionary).duplicate(true)

	return {
		"successful": 0,
		"unsuccessful": 0,
		"total_success_time": 0.0,
	}


func _get_current_attempt_elapsed_seconds() -> float:
	if attempt_started_at_msec <= 0:
		return 0.0
	return maxf(0.0, (Time.get_ticks_msec() - attempt_started_at_msec) / 1000.0)


func _refresh_stats_display() -> void:
	if not is_node_ready() or not stats_panel.visible:
		return
	for child in %Summary.get_children():
		%Summary.remove_child(child)
		child.queue_free()
	var rows := STATS.results(practice_stats, trainable_strat_ids)
	%Summary.add_child(STATS.summary(rows))
	var current := STATS.results(practice_stats, [current_strat_id])
	if current.is_empty():
		stats_label.text = "No attempts yet for this stratagem."
	else:
		var values := STATS.totals(current)
		stats_label.text = "Current stratagem     /     %s accuracy     •     %s average clear" % [
			values[0], values[3]
		]


func _on_viewport_size_changed() -> void:
	_apply_responsive_layout()


func _apply_responsive_layout(force := false) -> void:
	var viewport_size := get_viewport().get_visible_rect().size
	var touchscreen_available := GLOBAL_DATA.is_touch_device()
	var next_compact_mode := viewport_size.x < 940.0 or viewport_size.y < 650.0 or touchscreen_available
	var next_touch_layout := next_compact_mode or touchscreen_available
	var next_touch_landscape := next_touch_layout and viewport_size.x > viewport_size.y
	if (
		not force
		and next_compact_mode == compact_mode
		and next_touch_layout == touch_layout
		and next_touch_landscape == touch_landscape
	):
		return

	compact_mode = next_compact_mode
	touch_layout = next_touch_layout
	touch_landscape = next_touch_landscape
	var page_gutter := 10 if compact_mode else 24
	for side in ["margin_left", "margin_top", "margin_right", "margin_bottom"]:
		page_margin.add_theme_constant_override(side, page_gutter)
	root_layout.add_theme_constant_override("separation", 10 if compact_mode else 24)
	header.add_theme_constant_override("separation", 6 if compact_mode else 18)
	body.add_theme_constant_override("separation", 7 if touch_landscape else (10 if touch_layout else 20))
	body.custom_minimum_size = Vector2(0, 0)
	title_label.add_theme_font_size_override("font_size", 30 if compact_mode else 42)
	title_label.visible = not touch_landscape
	hint_label.add_theme_font_size_override("font_size", 13 if touch_landscape else (15 if compact_mode else 17))
	hint_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint_label.custom_minimum_size = Vector2(340, 0) if compact_mode else Vector2(0, 0)
	status_label.add_theme_font_size_override("font_size", 19 if compact_mode else 24)
	back_btn.custom_minimum_size = Vector2(82, 48) if compact_mode else Vector2(120, 48)
	settings_btn.custom_minimum_size = Vector2(104, 48) if compact_mode else Vector2(124, 44)
	github_link_btn.visible = not compact_mode
	github_link_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	mode_label.visible = not compact_mode
	training_area.vertical = not touch_landscape
	touch_row.vertical = not touch_landscape
	training_area.move_child(touch_controls, 0 if touch_landscape else 1)
	target_column.custom_minimum_size = Vector2(300, 0) if touch_landscape else Vector2.ZERO
	target_column.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	touch_controls.visible = touch_layout and not trainable_strat_ids.is_empty()
	next_up_panel.custom_minimum_size = Vector2(0, 0) if compact_mode else Vector2(860, 0)
	stats_panel.custom_minimum_size = Vector2(0, 0) if compact_mode else Vector2(860, 200)
	stats_panel.visible = not touch_layout and not trainable_strat_ids.is_empty()
	_refresh_stats_display()
	strategem_box.set_compact_mode(compact_mode)
	_apply_touch_control_size()
	_update_touch_hold_control()
	_update_controls_hint()
	_refresh_next_preview()


func _update_touch_hold_control() -> void:
	touch_hold_btn.visible = touch_layout and require_holding
	if not require_holding:
		touch_hold_active = false
	_apply_touch_control_size()


func _apply_touch_control_size() -> void:
	if not is_node_ready():
		return

	var viewport_size := get_viewport().get_visible_rect().size
	var gap := clampi(int(round(8.0 * touch_control_scale)), 7, 13)
	var desired_size := TOUCH_BUTTON_BASE_SIZE * touch_control_scale
	var available_button_size: float
	if touch_landscape:
		available_button_size = maxf(64.0, (viewport_size.y - 158.0 - gap) / 2.0)
	else:
		available_button_size = maxf(58.0, (viewport_size.x - 44.0 - (gap * 2.0)) / 3.0)
	var button_size := floorf(minf(desired_size, available_button_size))
	var button_minimum := Vector2(button_size, button_size)

	for control in [touch_blank_left, touch_blank_right, touch_up_btn, touch_left_btn, touch_down_btn, touch_right_btn]:
		control.custom_minimum_size = button_minimum
	touch_dpad.add_theme_constant_override("h_separation", gap)
	touch_dpad.add_theme_constant_override("v_separation", gap)
	touch_row.add_theme_constant_override("separation", gap)

	if touch_landscape:
		touch_hold_btn.custom_minimum_size = Vector2(maxf(88.0, button_size * 0.82), button_size * 2.0 + gap)
		touch_hold_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		touch_controls.custom_minimum_size = Vector2(
			button_size * 3.0 + gap * 2.0 + 24.0 + (touch_hold_btn.custom_minimum_size.x + gap if require_holding else 0.0),
			0
		)
	else:
		touch_hold_btn.custom_minimum_size = Vector2(0, maxf(68.0, button_size * 0.66))
		touch_hold_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		touch_controls.custom_minimum_size = Vector2(button_size * 3.0 + gap * 2.0 + 24.0, 0)
