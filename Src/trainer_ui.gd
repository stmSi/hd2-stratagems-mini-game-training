extends RefCounted

const DISPLAY = preload("res://Assets/fonts/BarlowCondensed-Bold.ttf")
const BODY = preload("res://Assets/fonts/Barlow-Medium.ttf")
const GOLD := Color("ffdb59")
const MINT := Color("61efc6")
const SOFT := Color("aac1d6")
const WHITE := Color("f1f7ff")
const INK := Color("101826")
const CORAL := Color("ff766c")


static func panel(fill: Color, edge: Color, padding := 0, radius := 6) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = edge
	style.set_border_width_all(1)
	style.set_corner_radius_all(radius)
	style.set_content_margin_all(padding)
	return style


static func make_theme() -> Theme:
	var theme := Theme.new()
	theme.default_font = BODY
	theme.default_font_size = 18
	theme.set_color("font_color", "Label", WHITE)
	theme.set_color("font_color", "LinkButton", SOFT)
	theme.set_color("font_hover_color", "LinkButton", GOLD)
	var normal := panel(Color("152435"), Color("364c62"), 8)
	var hover := panel(Color("203a50"), Color("75b9e8"), 8)
	var active := panel(Color("233f50"), MINT, 8)
	var disabled := panel(Color("101b28"), Color("25364a"), 8)
	var focus := panel(Color.TRANSPARENT, GOLD)
	for kind in ["Button", "OptionButton"]:
		theme.set_stylebox("normal", kind, normal)
		theme.set_stylebox("hover", kind, hover)
		theme.set_stylebox("pressed", kind, active)
		theme.set_stylebox("disabled", kind, disabled)
		theme.set_stylebox("focus", kind, focus)
		theme.set_color("font_color", kind, WHITE)
		theme.set_color("font_disabled_color", kind, Color("7a8fa3"))
	theme.set_stylebox("panel", "PopupMenu", panel(Color("0c1725"), Color("455c75"), 10))
	theme.set_stylebox("hover", "PopupMenu", hover)
	theme.set_constant("v_separation", "PopupMenu", 12)
	theme.set_color("font_hover_color", "PopupMenu", GOLD)
	theme.set_stylebox("scroll", "VScrollBar", panel(Color("142231"), Color("142231"), 4, 3))
	theme.set_stylebox("grabber", "VScrollBar", panel(Color("43647c"), Color("43647c"), 4, 3))
	theme.set_stylebox("grabber_highlight", "VScrollBar", panel(SOFT, SOFT, 4, 3))
	return theme


static func heading(control: Control, height: int, tint := WHITE) -> void:
	control.add_theme_font_override("font", DISPLAY)
	control.add_theme_font_size_override("font_size", height)
	control.add_theme_color_override("font_color", tint)


static func primary(button: Button) -> void:
	heading(button, 24, INK)
	button.add_theme_color_override("font_hover_color", INK)
	button.add_theme_color_override("font_pressed_color", INK)
	button.add_theme_color_override("font_disabled_color", Color("b1a474"))
	button.add_theme_stylebox_override("normal", panel(GOLD, Color("ffe891"), 8))
	button.add_theme_stylebox_override("hover", panel(Color("ffea8f"), Color.WHITE, 8))
	button.add_theme_stylebox_override("pressed", panel(Color("e7b733"), GOLD, 8))
	button.add_theme_stylebox_override("disabled", panel(Color("312f26"), Color("554d30"), 8))


static func pop(control: Control, from: float = 0.91) -> void:
	control.pivot_offset = control.size * 0.5
	control.scale = Vector2.ONE * from
	var tween := control.create_tween()
	tween.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(control, "scale", Vector2.ONE, 0.19)
