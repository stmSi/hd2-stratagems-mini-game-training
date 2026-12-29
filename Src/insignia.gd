extends Control


func _draw() -> void:
	var gold := Color("ffdb59")
	for i in 3:
		var x := 13 + i * 12
		draw_colored_polygon(PackedVector2Array([
			Vector2(x, 7), Vector2(x + 9, 7), Vector2(x - 3, 35), Vector2(x - 12, 35)
		]), gold)
