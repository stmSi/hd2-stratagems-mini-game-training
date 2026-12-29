extends BoxContainer
class_name StrategemBox

const UI = preload("res://Src/trainer_ui.gd")

@onready var strategem_icon: TextureRect = %StrategemIcon
@onready var strategem_name: Label = %StrategemName
@onready var strategem_codes: HFlowContainer = %StrategemCodes
@onready var strategem_info: HBoxContainer = %StrategemInfo
@onready var details: VBoxContainer = %Details

const ARROW_CODE_ICON = preload("uid://bs2ww5vda85fw")
@export var strat_id := ""
@export var preview_mode := false
@export var show_sequence := true
var strat_data: Dictionary = {}
var arrow_icons: Array[ArrowCodeIcon] = []
var base_scale := Vector2.ONE
var compact_mode := false

func _ready() -> void:
	base_scale = scale
	strategem_name.add_theme_font_override("font", UI.DISPLAY)
	_clear_codes()
	if strat_data.is_empty() and not strat_id.is_empty() and Global.has_stratagem(strat_id):
		strat_data = Global.get_stratagem(strat_id)
	if not strat_data.is_empty():
		_apply_strategem()
	else:
		strategem_icon.texture = null
		strategem_name.text = ""
		strategem_codes.visible = show_sequence


func set_strategem(next_strat_id: String, strat: Dictionary) -> void:
	strat_id = next_strat_id
	strat_data = strat
	if is_node_ready():
		_apply_strategem()


func set_preview_mode(value: bool) -> void:
	preview_mode = value
	if is_node_ready() and not strat_data.is_empty():
		_apply_strategem()


func set_show_sequence(value: bool) -> void:
	show_sequence = value
	if is_node_ready():
		strategem_codes.visible = show_sequence


func set_compact_mode(value: bool) -> void:
	compact_mode = value
	vertical = compact_mode
	alignment = BoxContainer.ALIGNMENT_CENTER
	add_theme_constant_override("separation", 8 if compact_mode else 20)
	strategem_info.alignment = BoxContainer.ALIGNMENT_CENTER
	strategem_icon.custom_minimum_size = Vector2(68, 68) if compact_mode else Vector2(100, 100)
	details.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	strategem_name.add_theme_font_size_override("font_size", 28 if compact_mode else 48)
	strategem_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER if compact_mode else HORIZONTAL_ALIGNMENT_LEFT
	strategem_name.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if compact_mode else TextServer.AUTOWRAP_OFF
	strategem_codes.alignment = FlowContainer.ALIGNMENT_CENTER if compact_mode else FlowContainer.ALIGNMENT_BEGIN
	strategem_codes.add_theme_constant_override("h_separation", 5 if compact_mode else 20)
	strategem_codes.add_theme_constant_override("v_separation", 5 if compact_mode else 0)
	_update_arrow_sizes()


func _apply_strategem() -> void:
	strategem_icon.texture = strat_data["icon"]
	strategem_name.text = strat_data["name"]
	_clear_codes()

	var sequence: Array = strat_data["sequence"]
	for code in sequence:
		var arrow: ArrowCodeIcon = ARROW_CODE_ICON.instantiate()
		arrow.set_arrow(code)
		strategem_codes.add_child(arrow)
		arrow_icons.append(arrow)

	strategem_codes.visible = show_sequence
	_update_arrow_sizes()
	if preview_mode:
		show_preview_sequence()
	else:
		set_input_progress(0)


func show_preview_sequence() -> void:
	for arrow in arrow_icons:
		arrow.scale = Vector2.ONE
		arrow.self_modulate = Color.WHITE


func set_input_progress(progress: int, failed_index: int = -1) -> void:
	for index in range(arrow_icons.size()):
		var arrow := arrow_icons[index]
		arrow.scale = Vector2.ONE
		if failed_index == index:
			arrow.self_modulate = Color(1.0, 0.4, 0.4, 1.0)
		elif index < progress:
			arrow.self_modulate = UI.MINT
		elif index == progress:
			arrow.self_modulate = UI.GOLD
		else:
			arrow.self_modulate = Color("688299")


func pulse_arrow(index: int, highlight := UI.GOLD) -> void:
	if index < 0 or index >= arrow_icons.size():
		return

	var arrow := arrow_icons[index]
	arrow.pivot_offset = arrow.size * 0.5
	arrow.self_modulate = highlight
	var tween := create_tween()
	tween.set_parallel(false)
	tween.set_trans(Tween.TRANS_BACK)
	tween.set_ease(Tween.EASE_OUT)
	tween.tween_property(arrow, "scale", Vector2(1.24, 1.24), 0.07)
	tween.set_trans(Tween.TRANS_SINE)
	tween.tween_property(arrow, "scale", Vector2(0.94, 0.94), 0.05)
	tween.tween_property(arrow, "scale", Vector2.ONE, 0.09)


func flash_failure() -> void:
	pivot_offset = size * 0.5
	self_modulate = Color(1.0, 0.78, 0.78, 1.0)
	var tween := create_tween()
	tween.set_parallel(true)
	tween.tween_property(self, "self_modulate", Color.WHITE, 0.2)
	tween.tween_property(self, "scale", base_scale * 1.04, 0.08)
	tween.chain().tween_property(self, "scale", base_scale * 0.98, 0.05)
	tween.tween_property(self, "scale", base_scale, 0.1)


func pulse_success() -> void:
	pivot_offset = size * 0.5
	self_modulate = Color(0.82, 1.0, 0.86, 1.0)
	var tween := create_tween()
	tween.set_parallel(true)
	tween.tween_property(self, "self_modulate", Color.WHITE, 0.28)
	tween.tween_property(self, "scale", base_scale * 1.05, 0.08)
	tween.chain().tween_property(self, "scale", base_scale * 0.98, 0.06)
	tween.tween_property(self, "scale", base_scale, 0.12)


func pulse_hold_ready() -> void:
	var tween := create_tween()
	tween.set_parallel(false)
	tween.set_trans(Tween.TRANS_BACK)
	tween.set_ease(Tween.EASE_OUT)
	tween.tween_property(self, "scale", base_scale * 1.03, 0.08)
	tween.set_trans(Tween.TRANS_SINE)
	tween.tween_property(self, "scale", base_scale, 0.12)


func _clear_codes() -> void:
	arrow_icons.clear()
	for child in strategem_codes.get_children():
		child.queue_free()


func _update_arrow_sizes() -> void:
	var arrow_size := 60.0 if arrow_icons.size() > 8 else 70.0
	if compact_mode:
		arrow_size = 34.0 if arrow_icons.size() <= 8 else 26.0
	for arrow in arrow_icons:
		arrow.custom_minimum_size = Vector2(arrow_size, arrow_size)
