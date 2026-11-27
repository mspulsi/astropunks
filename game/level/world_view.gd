extends Node2D
## Draws the Level from simulation snapshots: arena, heal zones, players,
## grunts and short effects for shots, blasts, stuns, zone drops and kills. The camera follows `me` (the local
## player), and positions are interpolated between the last two snapshots so
## 30 Hz simulation ticks look smooth at the display's frame rate.

const Tuning := preload("res://sim/tuning.gd")
const ROLE_INDEX := {"damager": 0, "support_tank": 1, "healer_enhancer": 2}
## World area visible on screen (the limited view), the same on every device:
## about 1000 x 460 units on a phone in landscape, squarer on an iPad.
const VIEW_AREA := 1000.0 * 460.0
## Shots are drawn as a short tracer flying at this speed (units/s), then a
## spark where they hit. The hit itself is instant (hitscan).
const TRACER_SPEED := 3500.0
const TRACER_LENGTH := 70.0
const SPARK_LIFE := 0.12
## The aim guide: a short band as wide as the shot, fading out.
const AIM_GUIDE_LENGTH := 130.0
const ARMOR_STEEL := Color("c9d3de")
const ARMOR_CRACK := Color("ffb347")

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
				var travel: float = (ev["from"] as Vector2).distance_to(ev["to"]) / TRACER_SPEED
				_effects.append({"type": "shot", "from": ev["from"], "to": ev["to"], "hit": ev.get("hit", -1) != -1,
					"travel": travel, "age": 0.0, "life": travel + SPARK_LIFE})
			"blast":
				_effects.append({"type": "blast", "at": ev["position"], "radius": ev["radius"], "age": 0.0, "life": 0.35})
			"killed":
				_effects.append({"type": "killed", "at": ev["position"], "age": 0.0, "life": 0.3})
			"heal_zone":
				_effects.append({"type": "heal_zone", "at": ev["position"], "radius": ev["radius"], "age": 0.0, "life": 0.4})
			"stun_shot":
				_effects.append({"type": "stun_shot", "from": ev["from"], "direction": ev["direction"],
					"range": ev["range"], "angle": deg_to_rad(ev["angle"]), "age": 0.0, "life": 0.3})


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

	for z: Dictionary in _curr.get("zones", []):
		_heal_zone(z)

	for e in _effects:
		var t: float = e["age"] / e["life"]
		match e["type"]:
			"stun_shot":
				# A wedge that sweeps out to its full reach, then fades.
				var c := UI.ROLE_COLORS[1]
				var origin: Vector2 = e["from"]
				var reach: float = e["range"] * minf(t * 4.0, 1.0)
				var mid: float = (e["direction"] as Vector2).angle()
				var half: float = e["angle"] / 2.0
				var pts := PackedVector2Array([origin])
				for i in 25:
					pts.append(origin + Vector2.from_angle(mid - half + 2.0 * half * i / 24.0) * reach)
				draw_colored_polygon(pts, Color(c, 0.3 * (1.0 - t)))
				draw_arc(origin, reach, mid - half, mid + half, 24, Color(c, 0.9 * (1.0 - t)), 3.0)
			"heal_zone":
				# A ring that ripples out to the zone's edge as it lands.
				draw_arc(e["at"], e["radius"] * (0.3 + 0.7 * t), 0, TAU, 48, Color(UI.ROLE_COLORS[2], 1.0 - t), 5.0)
			"blast":
				var c := UI.ROLE_COLORS[0]
				c.a = 0.5 * (1.0 - t)
				draw_circle(e["at"], e["radius"] * (0.6 + 0.4 * t), c)
				draw_arc(e["at"], e["radius"], 0, TAU, 48, Color(1, 1, 1, 0.8 * (1.0 - t)), 3.0)
			"killed":
				draw_arc(e["at"], 14.0 + 26.0 * t, 0, TAU, 24, Color(UI.ENEMY, 1.0 - t), 3.0)

	for g in _lerped("enemies"):
		var pos: Vector2 = g["position"]
		var kind: Dictionary = Tuning.ENEMIES.get(g["kind"], Tuning.ENEMIES["grunt"])
		var r_enemy: float = kind["radius"]
		var stunned: bool = g.get("stunned", false)
		var body := UI.ENEMY if g["kind"] == "grunt" else UI.ENEMY.darkened(0.35)
		draw_circle(pos, r_enemy, body.lerp(UI.MUTED, 0.55) if stunned else body)
		draw_arc(pos, r_enemy, 0, TAU, 24, UI.ENEMY.darkened(0.5), 2.0)
		match g.get("armor", "none"):
			"intact":
				_armor_plating(pos, r_enemy)
			"broken":
				_armor_broken(pos, r_enemy, g.get("armor_back_in", 0.0) / kind["armor"]["break"])
		if stunned:
			_stun_mark(pos, r_enemy + (6.0 if g.get("armor", "none") != "none" else 0.0))
		if g["health"] < g["max_health"]:
			var w := r_enemy * 2.3
			_bar(pos + Vector2(-w / 2.0, -r_enemy - 12), w, g["health"] / g["max_health"], UI.ENEMY)

	var r_player := Tuning.PLAYER_RADIUS
	for p in _lerped("players"):
		var pos: Vector2 = p["position"]
		var color: Color = UI.ROLE_COLORS[ROLE_INDEX.get(p["role"], 0)]
		if p["downed"]:
			_downed(p, pos, r_player, color)
			continue
		if p["id"] == me and aim.length() > Tuning.AIM_DEADZONE:
			_aim_guide(pos, aim.normalized(), Tuning.ROLES[p["role"]]["attack"].get("width", 4.0))
		var f: Vector2 = p["facing"]
		var tip := pos + f * (r_player + 9)
		draw_colored_polygon(PackedVector2Array([tip, pos + f.rotated(2.4) * r_player, pos + f.rotated(-2.4) * r_player]), color.lightened(0.3))
		if p.get("buffed", false):
			_buff_mark(pos, r_player)
		draw_circle(pos, r_player, color)
		if p["id"] == me:
			draw_arc(pos, r_player + 3, 0, TAU, 32, Color.WHITE, 2.0)

	for e in _effects:
		if e["type"] == "shot":
			_shot(e)


func _bar(at: Vector2, width: float, fraction: float, color: Color) -> void:
	draw_rect(Rect2(at, Vector2(width, 4)), Color(0, 0, 0, 0.6))
	draw_rect(Rect2(at, Vector2(width * clampf(fraction, 0.0, 1.0), 4)), color)


## A band from the edge of the player, as wide as the shot, fading to nothing.
func _aim_guide(pos: Vector2, dir: Vector2, width: float) -> void:
	var side := dir.orthogonal() * width / 2.0
	var start := pos + dir * (Tuning.PLAYER_RADIUS + 6.0)
	var end := start + dir * AIM_GUIDE_LENGTH
	var near := Color(1, 1, 1, 0.16)
	var far := Color(1, 1, 1, 0.0)
	draw_polygon(PackedVector2Array([start + side, end + side, end - side, start - side]),
		PackedColorArray([near, far, far, near]))


## A short bright streak flying from the shooter to where the shot stopped,
## then a small spark if it hit an enemy.
func _shot(e: Dictionary) -> void:
	var from: Vector2 = e["from"]
	var to: Vector2 = e["to"]
	var dist := from.distance_to(to)
	if e["age"] < e["travel"] and dist > 0.0:
		var dir := (to - from) / dist
		var head := minf(e["age"] * TRACER_SPEED + TRACER_LENGTH * 0.5, dist)
		var tail := maxf(head - TRACER_LENGTH, 0.0)
		draw_line(from + dir * tail, from + dir * head, Color(1, 0.9, 0.6, 0.35), 7.0)
		draw_line(from + dir * tail, from + dir * head, Color(1, 0.97, 0.85), 3.0)
	elif e["hit"]:
		var t: float = (e["age"] - e["travel"]) / SPARK_LIFE
		draw_circle(to, 4.0 + 8.0 * t, Color(1, 0.9, 0.6, 0.8 * (1.0 - t)))


## A heal zone on the ground: a soft Healer-green disc with a slowly turning
## dashed edge. It fades and blinks in its last second so players know to move on.
func _heal_zone(z: Dictionary) -> void:
	var c := UI.ROLE_COLORS[2]
	var left: float = z["time_left"]
	var fade := 1.0
	if left < 1.0:
		fade = 0.35 + 0.65 * absf(sin(left * TAU * 2.0))
	var pos: Vector2 = z["position"]
	var radius: float = z["radius"]
	draw_circle(pos, radius, Color(c, 0.16 * fade))
	var spin := Time.get_ticks_msec() / 2000.0
	for i in 16:
		var a := spin + TAU * i / 16.0
		draw_arc(pos, radius, a, a + TAU / 32.0, 6, Color(c, 0.85 * fade), 4.0)
	# A small plus in the middle.
	draw_line(pos + Vector2(-10, 0), pos + Vector2(10, 0), Color(c, 0.6 * fade), 4.0)
	draw_line(pos + Vector2(0, -10), pos + Vector2(0, 10), Color(c, 0.6 * fade), 4.0)


## Buffed (standing in a heal zone): a pulsing Healer-green glow and a plus
## floating above the player.
func _buff_mark(pos: Vector2, radius: float) -> void:
	var c := UI.ROLE_COLORS[2]
	var pulse := 0.5 + 0.5 * sin(Time.get_ticks_msec() / 150.0)
	draw_circle(pos, radius + 7.0 + 2.0 * pulse, Color(c, 0.25 + 0.15 * pulse))
	var top := pos + Vector2(0, -radius - 14.0)
	draw_line(top + Vector2(-5, 0), top + Vector2(5, 0), c, 3.0)
	draw_line(top + Vector2(0, -5), top + Vector2(0, 5), c, 3.0)


## A Downed player: gray with a cross. While they can still be revived, a
## dashed circle shows how close a teammate must stand, a ring in Warn red
## drains as they bleed out (blinking in the last few seconds), and a white arc
## fills while a revive is under way. Once out, they fade and the rings go.
func _downed(p: Dictionary, pos: Vector2, radius: float, color: Color) -> void:
	if p.get("out", false):
		draw_circle(pos, radius, Color(UI.MUTED.darkened(0.5), 0.6))
		draw_line(pos + Vector2(-7, -7), pos + Vector2(7, 7), Color(UI.MUTED, 0.7), 3.0)
		draw_line(pos + Vector2(-7, 7), pos + Vector2(7, -7), Color(UI.MUTED, 0.7), 3.0)
		return
	var reach: float = Tuning.REVIVE["range"]
	for i in 20:
		var a := TAU * i / 20.0
		draw_arc(pos, reach, a, a + TAU / 40.0, 4, Color(color, 0.45), 2.0)
	draw_circle(pos, radius, UI.MUTED.darkened(0.3))
	draw_arc(pos, radius, 0, TAU, 24, Color(color, 0.8), 2.0)
	draw_line(pos + Vector2(-8, -8), pos + Vector2(8, 8), UI.WARN, 3.0)
	draw_line(pos + Vector2(-8, 8), pos + Vector2(8, -8), UI.WARN, 3.0)
	var bleed: float = p.get("bleed_left", 0.0)
	var left := bleed / Tuning.REVIVE["bleed_out"]
	var alpha := 0.9
	if bleed < 5.0 and p.get("revive_progress", 0.0) == 0.0:
		alpha = 0.4 + 0.5 * absf(sin(Time.get_ticks_msec() / 160.0))
	draw_arc(pos, radius + 6.0, -PI / 2, -PI / 2 + TAU * left, 40, Color(UI.WARN, alpha), 4.0)
	var progress: float = p.get("revive_progress", 0.0)
	if progress > 0.0:
		draw_arc(pos, radius + 12.0, -PI / 2, -PI / 2 + TAU * progress, 40, Color.WHITE, 5.0)


## Intact armor: a thick steel ring with rivets, plainly a shell to crack.
func _armor_plating(pos: Vector2, radius: float) -> void:
	draw_arc(pos, radius + 2.0, 0, TAU, 32, ARMOR_STEEL, 6.0)
	for i in 6:
		draw_circle(pos + Vector2.from_angle(TAU * i / 6.0) * (radius + 2.0), 2.0, ARMOR_STEEL.darkened(0.5))


## Broken armor: the ring shattered into loose orange-edged shards, with a thin
## arc filling back in as the armor returns (left: 1 just broken, 0 back).
func _armor_broken(pos: Vector2, radius: float, left: float) -> void:
	for i in 6:
		var a := TAU * i / 6.0 + 0.25
		var out := Vector2.from_angle(a + TAU / 24.0) * 4.0  # shards knocked outward
		draw_arc(pos + out, radius + 3.0, a, a + TAU / 12.0, 4, Color(ARMOR_CRACK, 0.9), 4.0)
	var back := clampf(1.0 - left, 0.0, 1.0)
	if back > 0.0:
		draw_arc(pos, radius + 9.0, -PI / 2, -PI / 2 + TAU * back, 32, Color(ARMOR_STEEL, 0.6), 2.0)


## Stunned: a Support-blue ring with three dots circling it.
func _stun_mark(pos: Vector2, radius: float) -> void:
	var c := UI.ROLE_COLORS[1]
	draw_arc(pos, radius + 4.0, 0, TAU, 24, Color(c, 0.9), 2.0)
	var spin := Time.get_ticks_msec() / 250.0
	for i in 3:
		draw_circle(pos + Vector2.from_angle(spin + TAU * i / 3.0) * (radius + 4.0), 3.0, Color.WHITE)
