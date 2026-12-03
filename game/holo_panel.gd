class_name HoloPanel
extends PanelContainer
## The menus' "projected" panel (2026-12-02, the user's idea: a menu suspended
## by a projection): a translucent dark-blue pane with a thin glowing edge,
## corner brackets, and faint scanlines with a slow shimmer moving down it.
## (A projector beam below it was tried and dropped: the user only meant the
## panel itself to look projected.)

const EDGE := Color(UI.ACCENT, 0.45)


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var s := StyleBoxFlat.new()
	s.bg_color = Color(UI.SURFACE, 0.72)
	s.border_color = Color(UI.ACCENT, 0.22)
	s.set_border_width_all(1)
	s.set_corner_radius_all(4)
	s.content_margin_left = 18
	s.content_margin_right = 18
	s.content_margin_top = 20
	s.content_margin_bottom = 18
	s.shadow_color = Color(UI.ACCENT, 0.12)
	s.shadow_size = 22
	add_theme_stylebox_override("panel", s)


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	var w := size.x
	var h := size.y
	# Scanlines, and a slow brighter band drifting down.
	for y in range(3, int(h), 4):
		draw_line(Vector2(1, y), Vector2(w - 1, y), Color(UI.ACCENT, 0.035))
	var band := fmod(Time.get_ticks_msec() / 1000.0 * 60.0, h + 120.0) - 60.0
	for i in 12:
		var y := band + i * 5.0
		if y > 1.0 and y < h - 1.0:
			draw_line(Vector2(1, y), Vector2(w - 1, y), Color(UI.ACCENT, 0.03 * (1.0 - absf(i - 6) / 6.0)))
	# A light edge along the top, as if the projection is brightest there.
	draw_line(Vector2(w * 0.08, 0), Vector2(w * 0.92, 0), Color(UI.ACCENT, 0.6), 1.0)
	# Corner brackets.
	var arm := 16.0
	for corner in [Vector2(0, 0), Vector2(w, 0), Vector2(0, h), Vector2(w, h)]:
		var dx := arm if corner.x == 0 else -arm
		var dy := arm if corner.y == 0 else -arm
		draw_line(corner, corner + Vector2(dx, 0), EDGE, 2.0)
		draw_line(corner, corner + Vector2(0, dy), EDGE, 2.0)
