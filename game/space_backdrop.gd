class_name SpaceBackdrop
extends Control
## The Space Raiders backdrop behind every menu screen (restyled 2026-12-02 from
## the user's reference): a soft slate-blue sky that fades down to a dark
## grey-blue, with sparse pixel stars (dots, small crosses and a few
## four-point sparkles) in white, pale cyan, warm gold and dim slate, thinning
## out toward the bottom. Or the key art (res://art/key_art.png) scaled to
## cover, when given (the launch image).

const TOP := Color("2c4569")
const MIDDLE := Color("18243b")
const BOTTOM := Color("0e131c")  # where the menu panel sits: dark, so it reads clearly

const _TINTS := [Color("ffffff"), Color("ffffff"), Color("cfe9ff"), Color("8fd8ff"), Color("ffd98a"), Color("7d8fb0")]

var art: Texture2D = null  # drawn to cover the whole control when set
var _stars: Array[Dictionary] = []  # x, y (0..1), kind, tint, phase


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	while _stars.size() < 70:
		var y := rng.randf()
		if rng.randf() < y * 0.75:
			continue  # thinner toward the bottom
		var roll := rng.randf()
		var kind := "dot" if roll < 0.72 else ("cross" if roll < 0.9 else "sparkle")
		_stars.append({"x": rng.randf(), "y": y, "kind": kind,
			"tint": _TINTS[rng.randi() % _TINTS.size()], "phase": rng.randf() * TAU,
			"dim": rng.randf() < 0.25})


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	if art != null:
		# Cover: fill the control, cropping the art's overflow, centered.
		var tex_size := art.get_size()
		var scale_by := maxf(size.x / tex_size.x, size.y / tex_size.y)
		var drawn := tex_size * scale_by
		draw_texture_rect(art, Rect2((size - drawn) / 2.0, drawn), false)
		return
	var mid := size.y * 0.55
	draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(size.x, 0), Vector2(size.x, mid), Vector2(0, mid)]),
		PackedColorArray([TOP, TOP, MIDDLE, MIDDLE]))
	draw_polygon(PackedVector2Array([Vector2(0, mid), Vector2(size.x, mid), size, Vector2(0, size.y)]),
		PackedColorArray([MIDDLE, MIDDLE, BOTTOM, BOTTOM]))
	var t := Time.get_ticks_msec() / 1000.0
	for s: Dictionary in _stars:
		var at := Vector2(roundf(s.x * size.x), roundf(s.y * size.y))
		var c: Color = s.tint
		c.a = (0.35 if s.dim else 0.9) * (1.0 - 0.5 * s.y)
		match s.kind:
			"dot":
				draw_rect(Rect2(at, Vector2(2, 2)), c)
			"cross":
				draw_rect(Rect2(at + Vector2(-2, 0), Vector2(5, 1)), c)
				draw_rect(Rect2(at + Vector2(0, -2), Vector2(1, 5)), c)
			"sparkle":
				# A slow twinkle: the arms stretch and shrink.
				var arm := 5.0 + 3.0 * (0.5 + 0.5 * sin(t * 1.3 + s.phase))
				draw_circle(at, 5.0, Color(c, c.a * 0.18))
				draw_rect(Rect2(at + Vector2(-arm, -0.5), Vector2(arm * 2 + 1, 2)), Color(c, c.a * 0.8))
				draw_rect(Rect2(at + Vector2(-0.5, -arm), Vector2(2, arm * 2 + 1)), Color(c, c.a * 0.8))
				draw_rect(Rect2(at + Vector2(-1.5, -1.5), Vector2(4, 4)), c)
