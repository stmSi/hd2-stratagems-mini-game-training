extends MarginContainer

signal closed

const UI = preload("res://Src/trainer_ui.gd")
const DATA = preload("res://Src/Global.gd")
const METRICS = ["ACCURACY", "CLEARS", "RESETS", "AVG CLEAR"]
const TINTS = [UI.MINT, UI.WHITE, UI.CORAL, UI.GOLD]

var records: Array[Dictionary] = []
var table: VBoxContainer
var scroll: ScrollContainer
var sort_by: OptionButton
var compact := false
var queue_only := false


static func results(stats: Dictionary, ids: Array) -> Array[Dictionary]:
	var rows: Array[Dictionary] = []
	for id in ids:
		if not stats.has(id) or not DATA.has_stratagem(id):
			continue
		var entry: Dictionary = stats[id]
		var clears := int(entry.successful)
		var resets := int(entry.unsuccessful)
		if clears + resets == 0:
			continue
		rows.append({
			"id": id, "name": DATA.get_stratagem(id).name,
			"clears": clears, "resets": resets, "seconds": float(entry.total_success_time),
			"accuracy": float(clears) / (clears + resets),
			"average": float(entry.total_success_time) / clears if clears else -1.0,
		})
	return rows


static func totals(rows: Array[Dictionary]) -> Array:
	var clears := 0
	var resets := 0
	var seconds := 0.0
	for row in rows:
		clears += row.clears
		resets += row.resets
		seconds += row.seconds
	var attempts := clears + resets
	return [
		"%.0f%%" % (100.0 * clears / attempts) if attempts else "—",
		str(clears), str(resets), "%.2fs" % (seconds / clears) if clears else "—",
	]


static func summary(rows: Array[Dictionary], small := false) -> HBoxContainer:
	var values := totals(rows)
	var strip := HBoxContainer.new()
	strip.add_theme_constant_override("separation", 6 if small else 14)
	for i in METRICS.size():
		var card := PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var style := UI.panel(Color("112133"), Color("2b4159"), 6 if small else 12)
		style.border_width_bottom = 3
		style.border_color = Color(TINTS[i], 0.42)
		card.add_theme_stylebox_override("panel", style)
		var column := VBoxContainer.new()
		column.add_theme_constant_override("separation", 0)
		var value := Label.new()
		value.text = values[i]
		value.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		UI.heading(value, 25 if small else 38, TINTS[i])
		var caption := Label.new()
		caption.text = METRICS[i]
		caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		UI.heading(caption, 14 if small else 17, UI.SOFT)
		column.add_child(value)
		column.add_child(caption)
		card.add_child(column)
		strip.add_child(card)
	return strip


func _ready() -> void:
	theme = UI.make_theme()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	compact = get_viewport_rect().size.x < 740
	_build()
	get_viewport().size_changed.connect(_resize_layout)


func _resize_layout() -> void:
	var next_compact := get_viewport_rect().size.x < 740
	if next_compact != compact:
		compact = next_compact
		_build()
	_set_margins()


func _set_margins() -> void:
	var viewport := get_viewport_rect().size
	var gutter := 12 if compact or viewport.y < 600 else 32
	for side in ["left", "right"]:
		add_theme_constant_override("margin_" + side, maxi(gutter, int((viewport.x - 1040) / 2)))
	for side in ["top", "bottom"]:
		add_theme_constant_override("margin_" + side, gutter)


func _build() -> void:
	_set_margins()
	var sort_index := sort_by.selected if sort_by else 0
	for child in get_children():
		remove_child(child)
		child.queue_free()
	var layout := VBoxContainer.new()
	layout.add_theme_constant_override("separation", 12)
	add_child(layout)
	var top := HBoxContainer.new()
	layout.add_child(top)
	var title := Label.new()
	title.text = "QUEUE STATS" if queue_only else "ALL-TIME STATS"
	UI.heading(title, 30 if compact else 38)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(title)
	var back := Button.new()
	back.text = "Back"
	back.custom_minimum_size = Vector2(92, 44)
	back.pressed.connect(_close)
	top.add_child(back)
	layout.add_child(summary(records, compact))
	var tools := HBoxContainer.new()
	var sub := Label.new()
	sub.text = "STRATAGEMS   /   %02d" % records.size()
	UI.heading(sub, 18 if compact else 22, UI.GOLD)
	sub.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tools.add_child(sub)
	sort_by = OptionButton.new()
	for option in ["Lowest accuracy", "Most resets", "Slowest average", "Most clears", "Name"]:
		sort_by.add_item(option)
	sort_by.select(sort_index)
	sort_by.item_selected.connect(_sort_records)
	tools.add_child(sort_by)
	layout.add_child(tools)
	scroll = ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	layout.add_child(scroll)
	table = VBoxContainer.new()
	table.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	table.add_theme_constant_override("separation", 6)
	scroll.add_child(table)
	_sort_records(sort_index)


func _sort_records(index: int) -> void:
	for child in table.get_children():
		table.remove_child(child)
		child.queue_free()
	scroll.scroll_vertical = 0
	if records.is_empty():
		var empty := Label.new()
		empty.text = "Complete a sequence or make an attempt to see your results here."
		empty.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		empty.add_theme_color_override("font_color", UI.SOFT)
		table.add_child(empty)
		return
	records.sort_custom(func(a, b):
		match index:
			0:
				if a.accuracy != b.accuracy: return a.accuracy < b.accuracy
			1:
				if a.resets != b.resets: return a.resets > b.resets
			2:
				if a.average != b.average: return a.average > b.average
			3:
				if a.clears != b.clears: return a.clears > b.clears
		return a.name.naturalnocasecmp_to(b.name) < 0
	)
	for row in records:
		_add_row(row)


func _add_row(row: Dictionary) -> void:
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", UI.panel(Color("0d1b2bf5"), Color("273d53"), 12))
	table.add_child(card)
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 12)
	card.add_child(line)
	var icon := TextureRect.new()
	icon.texture = DATA.get_stratagem(row.id).icon
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.custom_minimum_size = Vector2(42, 42)
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	line.add_child(icon)
	var details := VBoxContainer.new()
	details.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.add_child(details)
	var name_label := Label.new()
	name_label.text = row.name
	name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	name_label.add_theme_font_size_override("font_size", 17 if compact else 20)
	details.add_child(name_label)
	var rate := float(row.accuracy)
	var tint := UI.MINT if rate >= 0.9 else (UI.GOLD if rate >= 0.7 else UI.CORAL)
	var bar := ProgressBar.new()
	bar.show_percentage = false
	bar.custom_minimum_size.y = 5
	bar.step = 0.01
	bar.value = rate * 100
	bar.add_theme_stylebox_override("background", UI.panel(Color("263d50"), Color("263d50"), 0, 2))
	bar.add_theme_stylebox_override("fill", UI.panel(tint, tint, 0, 2))
	details.add_child(bar)
	var accuracy := Label.new()
	accuracy.text = "%.0f%%" % (100 * rate)
	accuracy.custom_minimum_size.x = 55 if compact else 86
	accuracy.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	UI.heading(accuracy, 23 if compact else 27, tint)
	line.add_child(accuracy)
	var average: String = "%.2fs" % row.average if row.clears else "—"
	if compact:
		var counts := Label.new()
		counts.text = "%d %s   •   %d %s   •   %s avg" % [
			row.clears, "clear" if row.clears == 1 else "clears",
			row.resets, "reset" if row.resets == 1 else "resets", average
		]
		counts.add_theme_color_override("font_color", UI.SOFT)
		counts.add_theme_font_size_override("font_size", 14)
		counts.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		details.add_child(counts)
	else:
		var values := [str(row.clears), str(row.resets), average]
		for i in values.size():
			var metric := VBoxContainer.new()
			metric.custom_minimum_size.x = 92
			metric.add_theme_constant_override("separation", 0)
			line.add_child(metric)
			var value := Label.new()
			value.text = values[i]
			value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			metric.add_child(value)
			var label := Label.new()
			label.text = METRICS[i + 1]
			label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			UI.heading(label, 14, UI.SOFT)
			metric.add_child(label)


func _input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") and not sort_by.get_popup().visible:
		get_viewport().set_input_as_handled()
		_close()


func _close() -> void:
	closed.emit()
	queue_free()
