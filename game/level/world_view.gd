extends Node2D
## Draws the Level from simulation snapshots: arena, players, grunts and short
## effects for shots, blasts and kills. The camera follows `me` (the local
## player), and positions are interpolated between the last two snapshots so
## 30 Hz simulation ticks look smooth at the display's frame rate.

const Tuning := preload("res://sim/tuning.gd")
const ROLE_INDEX := {"damager": 0, "support_tank": 1, "healer_enhancer": 2}
## World area visible on screen (the limited view), the same on every device:
## about 1000 x 460 units on a phone in landscape, squarer on an iPad.
const VIEW_AREA := 1000.0 * 460.0

var me := 1
var arena := Vector2.ZERO
var aim := Vector2.ZERO  # local aim stick, for the aim guide

var _prev := {}
var _curr := {}
var _alpha := 1.0
var _effects: Array[Dictionary] = []  # {type, ..., age, life}


## Called after every simulation step.
func push_snapshot(snapshot: Dictionary) -> void:
	_prev = _curr if not _curr.is_empty() else snapshot
	_curr = snapshot
	for ev: Dictionary in snapshot["events"]:
		match ev["type"]:
			"shot":
				_effects.append({"type": "shot", "from": ev["from"], "to": ev["to"], "age": 0.0, "life": 0.08})
			"blast":
				_effects.append({"type": "blast", "at": ev["position"], "radius": ev["radius"], "age": 0.0, "life": 0.35})
			"killed":
				_effects.append({"type": "killed", "at": ev["position"], "age": 0.0, "life": 0.3})


## Fraction of the way from the previous to the current snapshot (0..1).
func set_alpha(alpha: float) -> void:
	_alpha = clampf(alpha, 0.0, 1.0)


func _process(delta: float) -> void:
	for e in _effects:
		e["age"] += delta
	_effects = _effects.filter(func(e: Dictionary) -> bool: return e["age"] < e["life"])
	var view := get_viewport_rect().size
	var zoom := sqrt(view.x * view.y / VIEW_AREA)
	scale = Vector2(zoom, zoom)
	position = view / 2.0 - _my_position() * zoom
	queue_redraw()


func _my_position() -> Vector2:
	for p in _lerped("players"):
		if p["id"] == me:
			return p["position"]
	return Vector2.ZERO


## Entities of one kind with positions interpolated between snapshots.
func _lerped(key: String) -> Array:
	if _curr.is_empty():
		return []
	var before := {}
	for x: Dictionary in _prev.get(key, []):
		before[x["id"]] = x["position"]
	var out := []
	for x: Dictionary in _curr[key]:
		var y := x.duplicate()
		if before.has(x["id"]):
			y["position"] = (before[x["id"]] as Vector2).lerp(x["position"], _alpha)
		out.append(y)
	return out


func _draw() -> void:
	var view := get_viewport_rect().size / scale.x
	var center := _my_position()
	# Floor beyond the arena, then the arena with a grid.
	draw_rect(Rect2(center - view, view * 2.0), UI.BG.darkened(0.35))
	if arena != Vector2.ZERO:
		var r := Rect2(-arena / 2.0, arena)
		draw_rect(r, UI.BG)
		var step := 80.0
		var x := r.position.x
		while x <= r.end.x:
			draw_line(Vector2(x, r.position.y), Vector2(x, r.end.y), UI.CARD, 2.0)
			x += step
		var y := r.position.y
		while y <= r.end.y:
			draw_line(Vector2(r.position.x, y), Vector2(r.end.x, y), UI.CARD, 2.0)
			y += step
		draw_rect(r, UI.LINE, false, 6.0)

	for e in _effects:
		var t: float = e["age"] / e["life"]
		match e["type"]:
			"blast":
				var c := UI.ROLE_COLORS[0]
				c.a = 0.5 * (1.0 - t)
				draw_circle(e["at"], e["radius"] * (0.6 + 0.4 * t), c)
				draw_arc(e["at"], e["radius"], 0, TAU, 48, Color(1, 1, 1, 0.8 * (1.0 - t)), 3.0)
			"killed":
				draw_arc(e["at"], 14.0 + 26.0 * t, 0, TAU, 24, Color(UI.ENEMY, 1.0 - t), 3.0)

	var r_enemy: float = Tuning.ENEMIES["grunt"]["radius"]
	for g in _lerped("enemies"):
		var pos: Vector2 = g["position"]
		draw_circle(pos, r_enemy, UI.ENEMY)
		draw_arc(pos, r_enemy, 0, TAU, 24, UI.ENEMY.darkened(0.4), 2.0)
		if g["health"] < g["max_health"]:
			_bar(pos + Vector2(-16, -r_enemy - 10), 32.0, g["health"] / g["max_health"], UI.ENEMY)

	var r_player := Tuning.PLAYER_RADIUS
	for p in _lerped("players"):
		var pos: Vector2 = p["position"]
		var color: Color = UI.ROLE_COLORS[ROLE_INDEX.get(p["role"], 0)]
		if p["downed"]:
			draw_circle(pos, r_player, UI.MUTED.darkened(0.3))
			draw_line(pos + Vector2(-8, -8), pos + Vector2(8, 8), UI.WARN, 3.0)
			draw_line(pos + Vector2(-8, 8), pos + Vector2(8, -8), UI.WARN, 3.0)
			continue
		if p["id"] == me and aim.length() > Tuning.AIM_DEADZONE:
			var reach: float = Tuning.ROLES[p["role"]]["attack"]["range"]
			draw_line(pos, pos + aim.normalized() * reach, Color(1, 1, 1, 0.12), 2.0)
		var f: Vector2 = p["facing"]
		var tip := pos + f * (r_player + 9)
		draw_colored_polygon(PackedVector2Array([tip, pos + f.rotated(2.4) * r_player, pos + f.rotated(-2.4) * r_player]), color.lightened(0.3))
		draw_circle(pos, r_player, color)
		if p["id"] == me:
			draw_arc(pos, r_player + 3, 0, TAU, 32, Color.WHITE, 2.0)

	for e in _effects:
		if e["type"] == "shot":
			var t: float = e["age"] / e["life"]
			draw_line(e["from"], e["to"], Color(1, 0.95, 0.7, 1.0 - t), 3.0)


func _bar(at: Vector2, width: float, fraction: float, color: Color) -> void:
	draw_rect(Rect2(at, Vector2(width, 4)), Color(0, 0, 0, 0.6))
	draw_rect(Rect2(at, Vector2(width * clampf(fraction, 0.0, 1.0), 4)), color)
