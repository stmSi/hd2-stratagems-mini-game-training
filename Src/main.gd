extends Node

const UI = preload("res://Src/trainer_ui.gd")
const STATS = preload("res://Src/stats_view.gd")

const GLOBAL_DATA = preload("res://Src/Global.gd")
const STRAT_ICON_SCENE = preload("uid://cw23thcgkm5wx")
const PRACTICE_STRAT_ITEM_SCENE = preload("res://Src/practice_strat_item.tscn")
const SETTINGS_POPUP_SCENE = preload("res://Src/settings_popup.tscn")
const CUSTOM_STRATAGEM_DIALOG_SCENE = preload("res://Src/custom_stratagem_dialog.tscn")

@onready var list_of_strats: VBoxContainer = %ListOfStrats
@onready var player_strats: VBoxContainer = %PlayerStrats
@onready var catalogue_scroll: ScrollContainer = %ListOfStratsScroll
@onready var warbond_filter: OptionButton = %WarbondFilter
@onready var queue_matches: Button = %QueueMatches
@onready var practice_list_label: Label = %PracticeListLabel
@onready var search_input: LineEdit = %SearchInput
@onready var search_clear_btn: Button = %SearchClearBtn
@onready var custom_stratagems_btn: Button = %CustomStratagemsBtn
@onready var github_link_btn: LinkButton = %GithubLinkBtn
@onready var install_offline_btn: Button = %InstallOfflineBtn
@onready var settings_toggle_btn: Button = %SettingsToggleBtn
@onready var clear_reset_btn: Button = %ClearResetBtn
@onready var train_btn: Button = %TrainBtn
@onready var page_margin: MarginContainer = %PageMargin
@onready var root_layout: VBoxContainer = %RootLayout
@onready var search_row: HBoxContainer = %SearchRow
@onready var content_split: BoxContainer = %ContentSplit
@onready var list_of_strats_padding: MarginContainer = %ListOfStratsPadding
@onready var queue_panel: VBoxContainer = %QueuePanel
@onready var action_row: HBoxContainer = %ActionRow

var catalogue_icons := {}
var selection_sound := AudioStreamPlayer.new()
var settings_popup: Control
var custom_stratagem_dialog: Window
var user_strat_list: Array[String] = []
var search_query := ""
var warbonds: Array[String] = []
var visible_strat_ids: Array[String] = []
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
var compact_mode := false
var stacked_mode := false
var catalogue_columns := 8


func _ready() -> void:
	%StatsBtn.pressed.connect(_open_stats)
	GLOBAL_DATA.load_custom_stratagems()
	_load_user_config()
	page_margin.theme = UI.make_theme()
	UI.primary(train_btn)
	UI.heading(practice_list_label, 26)
	queue_matches.add_theme_color_override("font_color", UI.MINT)
	warbond_filter.add_theme_color_override("font_color", UI.GOLD)
	search_input.add_theme_stylebox_override("normal", UI.panel(Color("0b1725"), Color("344961"), 12))
	search_input.add_theme_stylebox_override("focus", UI.panel(Color("0b1725"), UI.GOLD, 12))
	search_input.add_theme_color_override("font_placeholder_color", UI.SOFT)
	selection_sound.stream = preload("res://Assets/audio/tick_002.ogg")
	add_child(selection_sound)
	_apply_responsive_layout(true)
	get_viewport().size_changed.connect(_on_viewport_size_changed)
	_setup_settings_popup()
	_setup_custom_stratagem_dialog()
	_setup_warbond_filter()
	queue_matches.pressed.connect(_on_queue_matches_pressed)
	search_input.text_changed.connect(_on_search_text_changed)
	search_clear_btn.pressed.connect(_on_search_clear_pressed)
	custom_stratagems_btn.pressed.connect(_on_custom_stratagems_pressed)
	github_link_btn.pressed.connect(_on_github_link_pressed)
	install_offline_btn.pressed.connect(_on_install_offline_pressed)
	settings_toggle_btn.pressed.connect(_on_settings_pressed)
	clear_reset_btn.pressed.connect(_on_clear_saved_pressed)
	train_btn.pressed.connect(_on_train_pressed)
	_populate_stratagem_list()
	_refresh_saved_stratagems()
	_update_action_buttons()
	_update_install_offline_button()


func _open_stats() -> void:
	var stats := STATS.new()
	stats.records = STATS.results(practice_stats, practice_stats.keys())
	page_margin.hide()
	add_child(stats)
	stats.closed.connect(page_margin.show)


func _setup_settings_popup() -> void:
	settings_popup = SETTINGS_POPUP_SCENE.instantiate()
	add_child(settings_popup)
	settings_popup.config_changed.connect(_on_settings_popup_config_changed)
	settings_popup.popup_closed.connect(_on_settings_popup_closed)


func _setup_custom_stratagem_dialog() -> void:
	custom_stratagem_dialog = CUSTOM_STRATAGEM_DIALOG_SCENE.instantiate()
	add_child(custom_stratagem_dialog)
	custom_stratagem_dialog.catalogue_changed.connect(_on_custom_catalogue_changed)
	custom_stratagem_dialog.stratagem_deleted.connect(_on_custom_stratagem_deleted)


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
	var previous_show_arrows := show_stratagem_arrows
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

	if previous_show_arrows != show_stratagem_arrows:
		_refresh_saved_stratagems()
		_populate_stratagem_list()


func _setup_warbond_filter() -> void:
	for strat in GLOBAL_DATA.STRATAGEMS.values():
		if strat.has("warbond") and not warbonds.has(strat.warbond):
			warbonds.append(strat.warbond)
	warbonds.sort()
	warbond_filter.add_item("All stratagems")
	warbond_filter.add_item("Warbonds only")
	warbond_filter.add_separator()
	for warbond in warbonds:
		warbond_filter.add_item(warbond)
	warbond_filter.item_selected.connect(_on_warbond_selected)


func _on_warbond_selected(_index: int) -> void:
	catalogue_scroll.scroll_vertical = 0
	_populate_stratagem_list()


func _populate_stratagem_list() -> void:
	_clear_container(list_of_strats)
	visible_strat_ids.clear()
	catalogue_icons.clear()
	var by_warbond := warbond_filter.selected > 0
	var groups := {}
	var sections: Array = warbonds if by_warbond else GLOBAL_DATA.STRATAGEM_CATEGORY_ORDER
	for section in sections:
		groups[section] = []

	var catalogue := GLOBAL_DATA.get_all_stratagems()
	for strat_id in catalogue:
		var warbond: String = catalogue[strat_id].get("warbond", "")
		if by_warbond and warbond.is_empty():
			continue
		if warbond_filter.selected > 1 and warbond != warbond_filter.text:
			continue
		if _matches_search(strat_id):
			var section := warbond if by_warbond else GLOBAL_DATA.get_stratagem_category(strat_id)
			groups[section].append(strat_id)

	var section_parent: Container = list_of_strats
	if warbond_filter.selected == 1:
		var flow := HFlowContainer.new()
		flow.add_theme_constant_override("h_separation", 30)
		flow.add_theme_constant_override("v_separation", 24)
		list_of_strats.add_child(flow)
		section_parent = flow

	for section in sections:
		var strat_ids: Array = groups[section]
		if strat_ids.is_empty():
			continue
		strat_ids.sort_custom(_sort_stratagems_by_name)
		visible_strat_ids.append_array(strat_ids)
		_add_category_section(section_parent, section, strat_ids, by_warbond)

	if visible_strat_ids.is_empty():
		var empty_label := Label.new()
		empty_label.text = "No matches. Try another search or clear the filters."
		empty_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		list_of_strats.add_child(empty_label)
	_update_search_controls()


func _sort_stratagems_by_name(a: String, b: String) -> bool:
	return GLOBAL_DATA.get_stratagem(a)["name"] < GLOBAL_DATA.get_stratagem(b)["name"]


func _add_category_section(parent: Container, category: String, strat_ids: Array, by_warbond: bool) -> void:
	if by_warbond:
		var group := VBoxContainer.new()
		group.custom_minimum_size.x = 320 if compact_mode else 388
		group.add_theme_constant_override("separation", 16)
		parent.add_child(group)
		parent = group

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	parent.add_child(row)
	var label := Label.new()
	var title: String = category if by_warbond else GLOBAL_DATA.STRATAGEM_CATEGORY_LABELS[category]
	label.text = title.to_upper()
	var color: Color = GLOBAL_DATA.STRATAGEM_CATEGORY_COLORS.get(category, UI.GOLD)
	UI.heading(label, 21 if compact_mode else 25, color)
	row.add_child(label)
	var rule := ColorRect.new()
	rule.color = Color(color, 0.28)
	rule.custom_minimum_size.y = 1
	rule.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rule.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(rule)
	var count := Label.new()
	count.text = "%02d" % strat_ids.size()
	count.add_theme_color_override("font_color", UI.SOFT)
	count.add_theme_font_size_override("font_size", 15)
	row.add_child(count)

	var grid := GridContainer.new()
	grid.columns = mini(3, catalogue_columns) if by_warbond else catalogue_columns
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 10 if compact_mode or by_warbond else 22)
	grid.add_theme_constant_override("v_separation", 14 if compact_mode else 22)
	parent.add_child(grid)

	for strat_id in strat_ids:
		var icon = STRAT_ICON_SCENE.instantiate()
		catalogue_icons[strat_id] = icon
		if compact_mode:
			icon.custom_minimum_size = Vector2(72, 72)
		icon.set_stratagem(strat_id)
		icon.set_selected(user_strat_list.has(strat_id))
		icon.set_show_stratagem_arrows(show_stratagem_arrows)
		icon.pressed.connect(_on_strat_icon_pressed.bind(strat_id))
		if GLOBAL_DATA.is_custom_stratagem(strat_id):
			icon.manage_requested.connect(_on_custom_stratagem_manage_requested)
		if by_warbond:
			_add_warbond_tile(grid, icon, strat_id)
		else:
			grid.add_child(icon)


func _add_warbond_tile(grid: GridContainer, icon: TextureButton, strat_id: String) -> void:
	var tile := VBoxContainer.new()
	tile.custom_minimum_size.x = 100 if compact_mode else 122
	tile.add_theme_constant_override("separation", 10)
	grid.add_child(tile)
	icon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	tile.add_child(icon)
	var caption := Label.new()
	caption.text = GLOBAL_DATA.get_stratagem(strat_id)["name"]
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caption.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	caption.add_theme_font_size_override("font_size", 14 if compact_mode else 16)
	tile.add_child(caption)


func _refresh_saved_stratagems() -> void:
	_clear_container(player_strats)
	practice_list_label.text = "PRACTICE QUEUE    /    %02d" % user_strat_list.size()

	if user_strat_list.is_empty():
		var empty_label := Label.new()
		empty_label.text = "Select a stratagem or a Warbond to begin."
		empty_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		empty_label.custom_minimum_size.y = 84
		empty_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		empty_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		empty_label.add_theme_color_override("font_color", Color(1.0, 1.0, 1.0, 0.7))
		player_strats.add_child(empty_label)
		return

	for strat_id in user_strat_list:
		var item = PRACTICE_STRAT_ITEM_SCENE.instantiate()
		item.set_stratagem(strat_id)
		item.set_show_sequence(show_stratagem_arrows)
		item.remove_requested.connect(_on_saved_stratagem_remove_requested)
		player_strats.add_child(item)


func _matches_search(strat_id: String) -> bool:
	if search_query.is_empty():
		return true

	var strat: Dictionary = GLOBAL_DATA.get_stratagem(strat_id)
	var category := GLOBAL_DATA.get_stratagem_category(strat_id)

	return (
		strat["name"].to_lower().contains(search_query)
		or str(strat.get("warbond", "")).to_lower().contains(search_query)
		or strat_id.to_lower().replace("_", " ").contains(search_query)
		or strat_id.to_lower().contains(search_query)
		or GLOBAL_DATA.STRATAGEM_CATEGORY_LABELS[category].to_lower().contains(search_query)
		or (GLOBAL_DATA.is_custom_stratagem(strat_id) and "custom".contains(search_query))
	)


func _on_search_text_changed(next_text: String) -> void:
	search_query = next_text.strip_edges().to_lower().replace("’", "'")
	catalogue_scroll.scroll_vertical = 0
	_populate_stratagem_list()


func _on_search_clear_pressed() -> void:
	warbond_filter.select(0)
	search_input.text = ""
	_on_search_text_changed("")
	search_input.grab_focus()


func _on_queue_matches_pressed() -> void:
	for strat_id in visible_strat_ids:
		if not user_strat_list.has(strat_id):
			user_strat_list.append(strat_id)
	_queue_changed()


func _on_custom_stratagems_pressed() -> void:
	custom_stratagem_dialog.open_for()


func _on_custom_stratagem_manage_requested(strat_id: String) -> void:
	custom_stratagem_dialog.open_for(strat_id)


func _on_custom_catalogue_changed() -> void:
	_refresh_saved_stratagems()
	_populate_stratagem_list()
	_update_action_buttons()


func _on_custom_stratagem_deleted(strat_id: String) -> void:
	user_strat_list.erase(strat_id)
	practice_stats.erase(strat_id)
	_save_user_config()


func _on_github_link_pressed() -> void:
	var err := OS.shell_open(GLOBAL_DATA.GITHUB_REPO_URL)
	if err != OK:
		push_warning("Failed to open GitHub link: %s" % err)


func _on_install_offline_pressed() -> void:
	if not OS.has_feature("web"):
		return
	var result := str(JavaScriptBridge.eval(
		"window.hd2InstallApp ? window.hd2InstallApp() : 'manual'",
		true
	))
	match result:
		"installed":
			install_offline_btn.visible = false
		"prompted":
			install_offline_btn.text = "Install Prompt Opened"
		_:
			install_offline_btn.text = "Install: Use Brave Menu"


func _update_install_offline_button() -> void:
	install_offline_btn.visible = OS.has_feature("web")
	if not install_offline_btn.visible:
		return
	var state := str(JavaScriptBridge.eval(
		"window.hd2GetInstallState ? window.hd2GetInstallState() : 'manual'",
		true
	))
	if state == "installed":
		install_offline_btn.visible = false
	elif state == "ready":
		install_offline_btn.text = "Install Offline App"
	else:
		install_offline_btn.text = "Install / Add Offline App"


func _on_settings_pressed() -> void:
	if not settings_popup:
		return
	settings_popup.open_with_config(_build_settings_config())


func _on_settings_popup_config_changed(config: Dictionary) -> void:
	_apply_settings_config(config)
	_save_user_config()


func _on_settings_popup_closed() -> void:
	pass


func _on_strat_icon_pressed(strat_id: String) -> void:
	if user_strat_list.has(strat_id):
		user_strat_list.erase(strat_id)
	else:
		user_strat_list.append(strat_id)

	_queue_changed()


func _on_saved_stratagem_remove_requested(strat_id: String) -> void:
	if not user_strat_list.has(strat_id):
		return

	user_strat_list.erase(strat_id)
	_queue_changed()


func _on_clear_saved_pressed() -> void:
	if user_strat_list.is_empty():
		return

	user_strat_list.clear()
	_queue_changed()


func _queue_changed() -> void:
	_save_user_config()
	_refresh_saved_stratagems()
	for strat_id in catalogue_icons:
		var icon = catalogue_icons[strat_id]
		var selected := user_strat_list.has(strat_id)
		if icon.is_selected != selected:
			icon.set_selected(selected)
	_update_search_controls()
	_update_action_buttons()
	UI.pop(practice_list_label, 0.97)
	if audio_volume > 0:
		selection_sound.volume_db = GLOBAL_DATA.scale_volume_db(-13, audio_volume)
		selection_sound.pitch_scale = 1.12 if user_strat_list.size() > 0 else 0.88
		selection_sound.play()


func _on_train_pressed() -> void:
	if train_btn.disabled:
		return

	_save_user_config()
	var err := get_tree().change_scene_to_file(GLOBAL_DATA.TRAIN_SCENE_PATH)
	if err != OK:
		push_warning("Failed to open train scene: %s" % err)


func _update_search_controls() -> void:
	search_clear_btn.disabled = search_input.text.is_empty() and warbond_filter.selected == 0
	var remaining := 0
	for strat_id in visible_strat_ids:
		if not user_strat_list.has(strat_id):
			remaining += 1
	queue_matches.disabled = remaining == 0
	queue_matches.text = "Add all (%d)" % remaining
	if remaining == 0:
		queue_matches.text = "No matches" if visible_strat_ids.is_empty() else "All queued"


func _update_action_buttons() -> void:
	clear_reset_btn.disabled = user_strat_list.is_empty()
	train_btn.disabled = GLOBAL_DATA.get_trainable_strat_ids(user_strat_list).is_empty()


func _on_viewport_size_changed() -> void:
	_apply_responsive_layout()


func _apply_responsive_layout(force := false) -> void:
	var viewport_size := get_viewport().get_visible_rect().size
	var viewport_width := viewport_size.x
	var touchscreen_available := GLOBAL_DATA.is_touch_device()
	var next_compact_mode := viewport_width < 1060.0 or viewport_size.y < 650.0 or touchscreen_available
	var next_stacked_mode := viewport_width < 840.0 and viewport_width <= viewport_size.y
	# Reserve the queue, margins, scrollbar and gap before fitting icon cells.
	var next_columns := clampi(int((viewport_width - 506.0) / 102.0), 1, 8)
	if next_compact_mode:
		var available := viewport_width - (50.0 if next_stacked_mode else 380.0)
		next_columns = clampi(int(available / 82.0), 1, 5)

	var layout_changed := force or next_compact_mode != compact_mode or next_stacked_mode != stacked_mode
	var columns_changed := force or next_columns != catalogue_columns
	compact_mode = next_compact_mode
	stacked_mode = next_stacked_mode
	catalogue_columns = next_columns

	var page_gutter := 10 if compact_mode else 20
	for side in ["margin_left", "margin_top", "margin_right", "margin_bottom"]:
		page_margin.add_theme_constant_override(side, page_gutter)
	root_layout.add_theme_constant_override("separation", 10 if compact_mode else 18)
	search_row.add_theme_constant_override("separation", 6 if compact_mode else 12)
	content_split.vertical = stacked_mode
	content_split.add_theme_constant_override("separation", 10 if compact_mode else 18)
	search_input.placeholder_text = "Search" if compact_mode else "Search stratagems or Warbonds"
	UI.heading(%Brand, 23 if stacked_mode else (30 if compact_mode else 38))
	%Insignia.visible = not stacked_mode
	%QueueFrame.add_theme_stylebox_override("panel", UI.panel(
		Color("0b1624ed"), Color("38516b"), 10 if compact_mode else 16, 9
	))
	var input_row: HBoxContainer = search_row if stacked_mode else %Filters
	if search_input.get_parent() != input_row:
		search_input.reparent(input_row, false)
		search_clear_btn.reparent(input_row, false)
		input_row.move_child(search_input, 0)
		input_row.move_child(search_clear_btn, 1)
	search_row.visible = stacked_mode
	warbond_filter.size_flags_horizontal = Control.SIZE_EXPAND_FILL if stacked_mode else Control.SIZE_FILL
	warbond_filter.custom_minimum_size.x = 0 if stacked_mode else (179 if compact_mode else 240)
	settings_toggle_btn.custom_minimum_size.x = 84 if compact_mode else 112
	%Filters.add_theme_constant_override("separation", 6 if compact_mode else 10)
	if stacked_mode:
		queue_panel.custom_minimum_size = Vector2(0, 270)
	elif compact_mode:
		queue_panel.custom_minimum_size = Vector2(300, 0)
	else:
		queue_panel.custom_minimum_size = Vector2(388, 0)
	queue_panel.add_theme_constant_override("separation", 8 if compact_mode else 12)
	action_row.add_theme_constant_override("separation", 10 if compact_mode else 12)

	search_clear_btn.custom_minimum_size = Vector2(64, 48) if compact_mode else Vector2(80, 42)
	custom_stratagems_btn.custom_minimum_size = Vector2(94, 44) if compact_mode else Vector2(178, 42)
	custom_stratagems_btn.text = "+ Custom" if compact_mode else "+ Custom Stratagem"
	github_link_btn.visible = not compact_mode
	github_link_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	clear_reset_btn.custom_minimum_size = Vector2(0, 54) if compact_mode else Vector2(114, 56)
	clear_reset_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL if compact_mode else Control.SIZE_SHRINK_CENTER
	train_btn.custom_minimum_size = Vector2(0, 58) if compact_mode else Vector2(190, 56)
	train_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL

	var catalogue_gutter := 8 if compact_mode else 16
	list_of_strats_padding.add_theme_constant_override("margin_left", catalogue_gutter)
	list_of_strats_padding.add_theme_constant_override("margin_right", catalogue_gutter)
	list_of_strats_padding.add_theme_constant_override("margin_top", 10 if compact_mode else 18)
	list_of_strats_padding.add_theme_constant_override("margin_bottom", 10 if compact_mode else 18)

	if is_node_ready() and list_of_strats.get_child_count() > 0 and (layout_changed or columns_changed):
		_populate_stratagem_list()


func _clear_container(container: Node) -> void:
	for child in container.get_children():
		child.queue_free()


func _load_user_config() -> void:
	var config := GLOBAL_DATA.load_practice_config()
	user_strat_list.clear()
	var loaded_strat_ids: Array = config["selected_strat_ids"]
	for strat_id in loaded_strat_ids:
		user_strat_list.append(str(strat_id))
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


func _save_user_config() -> void:
	var err := GLOBAL_DATA.save_practice_config(
		user_strat_list,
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
