extends Node2D
## Draws the Level from simulation snapshots: arena or map terrain, heal zones, players,
## grunts and short effects for shots, blasts, stuns, zone drops and kills. The camera follows `me` (the local
## player), and positions are interpolated between the last two snapshots so
## 30 Hz simulation ticks look smooth at the display's frame rate.

const Tuning := preload("res://sim/tuning.gd")
const Sight := preload("res://level/sight.gd")
## Line of sight on maps (ticket 25, ON HOLD since 2026-11-29): rock and the
## map's edge cast shadows and hide enemies behind them. The user found it
## interesting but isn't sure it's wanted, so it's switched off; flip this to
## try it again. (Blacking out unexplored ground was dropped: with a phone-sized
## view it adds nothing; it's a minimap idea, see the spec's Further Notes.)
const LINE_OF_SIGHT := false
const SIGHT_RADIUS := 720.0  # how far the local player sees (covers the screen)
const OUT_OF_SIGHT := Color(0.04, 0.05, 0.09, 0.5)
const ROLE_INDEX := {"damager": 0, "support_tank": 1, "healer_enhancer": 2}
## World area visible on screen (the limited view), the same on every device:
## about 1250 x 575 units on a phone in landscape, squarer on an iPad.
## Zoomed out from 1000 x 460 (2026-11-26) once maps ran up the screen, where
## the short side of the view is the way ahead.
const VIEW_AREA := 1250.0 * 575.0
## Shots are drawn as a short tracer flying at this speed (units/s), then a
## spark where they hit. The hit itself is instant (hitscan).
const TRACER_SPEED := 3500.0
const TRACER_LENGTH := 70.0
const SPARK_LIFE := 0.12
## The aim guide: a short band as wide as the shot, fading out.
const AIM_GUIDE_LENGTH := 130.0
const ARMOR_STEEL := Color("c9d3de")
## Enemy attacks (ticket 29): the body flashing brighter while winding up,
## acid-yellow globs, and lobs with a red landing marker that fills as they fall.
const WINDUP_GLOW := Color("fff1b0")
const GLOB := Color("d4f046")
const LOB_SHOT := Color("ff9a3c")
const DANGER := Color("ff4d4d")
## The boss (ticket 18): a big plum construct; its charge line and slam circle are red.
const WARDEN_BODY := Color("7d3a72")
## Beacons (ticket 26): a pylon with the area to stand in; the Checkpoint's glows.
const BEACON_IDLE := Color("9fe3ff")
const BEACON_ACTIVE := Color("4dffd2")
## Role attacks (ticket 30): the Support/Tank's slash wave glows like an energy blade.
const BLADE := Color("dff4ff")
const HEALER_BOLT := Color("c9ffd9")
## Terrain, in the futuristic-space direction (ticket 16). Flat shapes for
## now: violet-gray rock, teal water with a bright shore, blue-green alien
## plants drawn over the players inside them. Lightened from a near-black
## first pass (2026-11-26: "something a little lighter"), keeping mid-tone
## floors so the Role colors, red enemies and white effects still stand out.
const SOLID_FILL := Color("7a7493")
const SOLID_TOP := Color("8d87a8")
const SOLID_EDGE := Color("5b5575")
const GAP_FILL := Color("2d7a8a")
const GAP_DEEP := Color("236473")
const GAP_SHORE := Color("9ce6ea")
const COVER_FILL := Color("3c9a83")
const COVER_LEAF := [Color("5cc0a1"), Color("47a98c"), Color("7fd6b9")]
## Off the map: a dusky blue-violet sky with stars.
const VOID := Color("232c48")
## Area styles: floor, the rim drawn just outside the Area's edge (a cliff, a
## station wall, a hedge, a glowing arena wall), and the floor detail.
const STYLES := {
	"open": {"floor": Color("5b675f"), "rim": Color("7f8a80"), "rim_width": 26.0, "detail": Color("67746b")},
	"interior": {"floor": Color("5d6475"), "rim": Color("c8cfdb"), "rim_width": 26.0, "detail": Color("6a7284")},
	"forest": {"floor": Color("435a4b"), "rim": Color("2f4c3a"), "rim_width": 34.0, "detail": Color("4d6655")},
	"arena": {"floor": Color("5e4e68"), "rim": Color("e690b1"), "rim_width": 22.0, "detail": Color("6b5a76")},
}
## The plain practice arena: floor, grid and the ground beyond it.
const ARENA_FLOOR := Color("525e5a")
const ARENA_GRID := Color("5d6a65")
const ARENA_EDGE := Color("8a958f")
const ARENA_BEYOND := Color("2f3836")
## A thin dark edge around every player and enemy so they read on any floor.
const BODY_EDGE := Color(0.08, 0.09, 0.1, 0.85)
const ARMOR_CRACK := Color("ffb347")

var me := 1
var arena := Vector2.ZERO
var aim := Vector2.ZERO  # local aim stick, for the aim guide
var names := {}  # player id -> display name, drawn under the other players (ticket 19)
var ability_aim := Vector2.ZERO  # local ability stick while aiming (ticket 31), for the preview

var _prev := {}
var _curr := {}
var _alpha := 1.0
var _effects: Array[Dictionary] = []  # {type, ..., age, life}
var _solids: Array[PackedVector2Array] = []
var _solid_tops: Array[PackedVector2Array] = []
var _gaps: Array[PackedVector2Array] = []
var _gap_deeps: Array[PackedVector2Array] = []
var _covers: Array[PackedVector2Array] = []
var _leaves: Array[Vector3] = []  # x, y, radius of the leaf blobs drawn on Cover
var _areas: Array[Dictionary] = []  # {polygon, style, closed (outline), details: [Vector3], tiles: [Rect2], rings: {center, radii}}
var _stars: Array[Vector3] = []  # x, y, size
var _alerts := {}  # enemy id -> seconds left showing its "!" (it just woke)
var _sight: Sight = null  # maps only
var _visible := PackedVector2Array()  # the local player's visible area
var _visible_from := Vector2.INF  # where it was worked out from
var _swing_way := {}  # player id -> 1 or -1, the side their last slash was swung from


## The Level's map (Simulation.map_of), or {} for a plain arena. Sets the
## arena to the map's size and prepares the terrain shapes once.
func set_map(map: Dictionary) -> void:
	if map.is_empty():
		return
	if LINE_OF_SIGHT:
		_sight = Sight.new(map)
	var rng := RandomNumberGenerator.new()
	rng.seed = 16
	var bounds := Rect2()
	for area: Dictionary in map.get("areas", []):
		var poly := PackedVector2Array(area["points"])
		var style: String = area.get("style", "open")
		var box := Simulation._box_of(poly)
		bounds = box if bounds.size == Vector2.ZERO else bounds.merge(box)
		var closed := poly.duplicate()
		closed.append(poly[0])
		# Each Area gets its own slight tint of its style's floor, so neighbours
		# of the same style still read as different places (ticket 24).
		var hue := float(absi(hash(area["name"])) % 360) / 360.0
		var floor_color: Color = STYLES.get(style, STYLES["open"])["floor"]
		floor_color = floor_color.lerp(Color.from_hsv(hue, 0.4, floor_color.v), 0.22)
		var info := {"polygon": poly, "style": style, "closed": closed, "details": [], "tiles": [], "rings": {}, "floor": floor_color}
		match style:
			"interior":
				# Floor plates: grid squares wholly inside the Area.
				var step := 64.0
				var y := floorf(box.position.y / step) * step
				while y < box.end.y:
					var x := floorf(box.position.x / step) * step
					while x < box.end.x:
						var cell := Rect2(x, y, step, step)
						if [cell.position, Vector2(cell.end.x, y), cell.end, Vector2(x, cell.end.y)].all(
								func(c: Vector2) -> bool: return Geometry2D.is_point_in_polygon(c, poly)):
							info["tiles"].append(cell)
						x += step
					y += step
			"arena":
				var center := box.get_center()
				var inner := INF
				for i in poly.size():
					inner = minf(inner, center.distance_to(Geometry2D.get_closest_point_to_segment(center, poly[i], poly[(i + 1) % poly.size()])))
				var radii := []
				var r := 70.0
				while r < inner - 20.0:
					radii.append(r)
					r += 70.0
				info["rings"] = {"center": center, "radii": radii}
			_:
				# Pebbles on open ground, moss in the forest.
				var gap := 70.0 if style == "open" else 55.0
				var y := box.position.y
				while y < box.end.y:
					var x := box.position.x
					while x < box.end.x:
						var at := Vector2(x, y) + Vector2(rng.randf_range(-20, 20), rng.randf_range(-20, 20))
						if Geometry2D.is_point_in_polygon(at, poly):
							info["details"].append(Vector3(at.x, at.y, rng.randf_range(3.0, 7.0) if style == "open" else rng.randf_range(10.0, 22.0)))
						x += gap
					y += gap
		_areas.append(info)
	var space := bounds.grow(1200.0)
	for i in int(space.get_area() / 25000.0):
		_stars.append(Vector3(rng.randf_range(space.position.x, space.end.x), rng.randf_range(space.position.y, space.end.y), rng.randf_range(0.8, 2.4)))
	for b: Dictionary in map.get("barriers", []):
		var poly := PackedVector2Array(b["points"])
		match b["kind"]:
			"solid":
				_solids.append(poly)
				for inner in Geometry2D.offset_polygon(poly, -12.0):
					_solid_tops.append(inner)
			"gap":
				_gaps.append(poly)
				for inner in Geometry2D.offset_polygon(poly, -40.0):
					_gap_deeps.append(inner)
			"cover":
				_covers.append(poly)
				var box := Rect2(poly[0], Vector2.ZERO)
				for q in poly:
					box = box.expand(q)
				var y := box.position.y
				while y <= box.end.y:
					var x := box.position.x
					while x <= box.end.x:
						var at := Vector2(x, y) + Vector2(rng.randf_range(-10, 10), rng.randf_range(-10, 10))
						if Geometry2D.is_point_in_polygon(at, poly):
							_leaves.append(Vector3(at.x, at.y, rng.randf_range(12.0, 20.0)))
						x += 30.0
					y += 30.0


## Called after every simulation step.
func push_snapshot(snapshot: Dictionary) -> void:
	_prev = _curr if not _curr.is_empty() else snapshot
	_curr = snapshot
	for ev: Dictionary in snapshot["events"]:
		match ev["type"]:
			"shot":
				var travel: float = (ev["from"] as Vector2).distance_to(ev["to"]) / TRACER_SPEED
				_effects.append({"type": "shot", "from": ev["from"], "to": ev["to"], "hit": ev.get("hit", -1) != -1,
					"travel": travel, "age": 0.0, "life": travel + SPARK_LIFE,
					"healer": _role_of(snapshot, ev["player"]) == "healer_enhancer"})
			"slash":
				# Swings alternate sides, so the waves tilt back and forth.
				var way: float = -_swing_way.get(ev["player"], -1.0)
				_swing_way[ev["player"]] = way
				_effects.append({"type": "slash", "from": ev["from"], "direction": ev["direction"], "way": way,
					"range": ev["range"], "width_near": ev["width_near"], "width_far": ev["width_far"],
					"shown": ev.get("shown", ev["range"]), "age": 0.0, "life": 0.26})
			"blast":
				_effects.append({"type": "blast", "at": ev["position"], "radius": ev["radius"], "age": 0.0, "life": 0.35})
			"killed":
				_effects.append({"type": "killed", "at": ev["position"], "age": 0.0, "life": 0.3})
			"alert":
				for id: int in ev["enemies"]:
					_alerts[id] = 0.9
			"player_hit":
				_effects.append({"type": "player_hit", "at": ev["position"], "age": 0.0, "life": 0.25})
			"splash":
				_effects.append({"type": "splash", "at": ev["position"], "radius": ev["radius"], "age": 0.0, "life": 0.4})
			"fizzle":
				_effects.append({"type": "fizzle", "at": ev["position"], "age": 0.0, "life": 0.2})
			"heal_zone":
				_effects.append({"type": "heal_zone", "at": ev["position"], "radius": ev["radius"], "age": 0.0, "life": 0.4})
			"stun_shot":
				_effects.append({"type": "stun_shot", "from": ev["from"], "direction": ev["direction"],
					"range": ev["range"], "angle": deg_to_rad(ev["angle"]), "age": 0.0, "life": 0.3})


static func _role_of(snapshot: Dictionary, id: int) -> String:
	for p: Dictionary in snapshot["players"]:
		if p["id"] == id:
			return p["role"]
	return ""


## Fraction of the way from the previous to the current snapshot (0..1).
func set_alpha(alpha: float) -> void:
	_alpha = clampf(alpha, 0.0, 1.0)


func _process(delta: float) -> void:
	for id in _alerts.keys():
		_alerts[id] -= delta
		if _alerts[id] <= 0.0:
			_alerts.erase(id)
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
	var seen := Rect2(center - view, view * 2.0)
	if _areas.is_empty():
		# Floor beyond the arena (the arena itself is drawn below).
		draw_rect(seen, ARENA_BEYOND)
	else:
		_draw_map_ground(seen)
	if arena != Vector2.ZERO:
		var r := Rect2(-arena / 2.0, arena)
		draw_rect(r, ARENA_FLOOR)
		var step := 80.0
		var x := r.position.x
		while x <= r.end.x:
			draw_line(Vector2(x, r.position.y), Vector2(x, r.end.y), ARENA_GRID, 2.0)
			x += step
		var y := r.position.y
		while y <= r.end.y:
			draw_line(Vector2(r.position.x, y), Vector2(r.end.x, y), ARENA_GRID, 2.0)
			y += step
		draw_rect(r, ARENA_EDGE, false, 6.0)

	for poly in _gaps:
		draw_colored_polygon(poly, GAP_FILL)
	for poly in _gap_deeps:
		draw_colored_polygon(poly, GAP_DEEP)
	for poly in _gaps:
		_outline(poly, GAP_SHORE, 3.0)
	for poly in _solids:
		draw_colored_polygon(poly, SOLID_FILL)
	for poly in _solid_tops:
		draw_colored_polygon(poly, SOLID_TOP)
	for poly in _solids:
		_outline(poly, SOLID_EDGE, 3.0)

	for b: Dictionary in _curr.get("beacons", []):
		_beacon(b)
	for z: Dictionary in _curr.get("zones", []):
		_heal_zone(z)

	for e in _effects:
		var t: float = e["age"] / e["life"]
		match e["type"]:
			"stun_shot":
				# A shield bash: a curved shield face driven out to the cone's
				# reach, a faint wake behind it, then a fade.
				var c := UI.ROLE_COLORS[1]
				var origin: Vector2 = e["from"]
				var reach: float = e["range"] * (1.0 - pow(1.0 - minf(t * 2.5, 1.0), 3.0))
				var mid: float = (e["direction"] as Vector2).angle()
				var half: float = e["angle"] / 2.0
				var pts := PackedVector2Array([origin])
				for i in 25:
					pts.append(origin + Vector2.from_angle(mid - half + 2.0 * half * i / 24.0) * reach)
				draw_colored_polygon(pts, Color(c, 0.18 * (1.0 - t)))
				draw_arc(origin, reach, mid - half, mid + half, 24, Color(c, 0.95 * (1.0 - t)), 12.0)
				draw_arc(origin, reach, mid - half * 0.8, mid + half * 0.8, 24, Color(1, 1, 1, 0.85 * (1.0 - t)), 3.0)
				draw_arc(origin, reach - 9.0, mid - half * 0.6, mid + half * 0.6, 24, Color(c.lightened(0.4), 0.7 * (1.0 - t)), 2.0)
			"slash":
				_slash_wave(e, t)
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
			"player_hit":
				draw_circle(e["at"], 6.0 + 12.0 * t, Color(DANGER, 0.8 * (1.0 - t)))
			"splash":
				draw_circle(e["at"], e["radius"] * (0.5 + 0.5 * t), Color(LOB_SHOT, 0.45 * (1.0 - t)))
				draw_arc(e["at"], e["radius"], 0, TAU, 32, Color(DANGER, 1.0 - t), 3.0)
			"fizzle":
				draw_circle(e["at"], 4.0 + 6.0 * t, Color(GLOB, 0.6 * (1.0 - t)))

	var eye := _my_position()
	_update_sight(eye)
	for g in _lerped("enemies"):
		var pos: Vector2 = g["position"]
		if not _in_sight(eye, pos):
			continue  # out of the local player's sight: not drawn
		var kind: Dictionary = Tuning.ENEMIES.get(g["kind"], Tuning.ENEMIES["grunt"])
		var r_enemy: float = kind["radius"]
		var stunned: bool = g.get("stunned", false)
		var body := UI.ENEMY if g["kind"] == "grunt" else UI.ENEMY.darkened(0.35)
		if g.get("boss", false):
			body = WARDEN_BODY
			_telegraph(g.get("telegraph", {}))
		var asleep: bool = not g.get("awake", true)
		if asleep:
			body = Color(body.darkened(0.35).lerp(UI.MUTED, 0.3), 0.75)  # dimmed: hasn't noticed you
		if g.get("winding", false) and not stunned:
			# About to fire: the body brightens in and out (playtest: no ring or "!").
			var pulse := 0.5 - 0.5 * cos(Time.get_ticks_msec() / 70.0)
			body = body.lerp(WINDUP_GLOW, 0.15 + 0.4 * pulse)
		draw_circle(pos, r_enemy, body.lerp(UI.MUTED, 0.55) if stunned else body)
		draw_arc(pos, r_enemy, 0, TAU, 24, BODY_EDGE, 2.0)
		match g.get("armor", "none"):
			"intact":
				_armor_plating(pos, r_enemy)
			"broken":
				_armor_broken(pos, r_enemy, g.get("armor_back_in", 0.0) / kind["armor"]["break"])
		if stunned:
			_stun_mark(pos, r_enemy + (6.0 if g.get("armor", "none") != "none" else 0.0))
		elif _alerts.has(g["id"]):
			_alert_mark(pos, r_enemy, _alerts[g["id"]])
		if g["health"] < g["max_health"]:
			var w := r_enemy * 2.3
			_bar(pos + Vector2(-w / 2.0, -r_enemy - 12), w, g["health"] / g["max_health"], UI.ENEMY)

	var r_player := Tuning.PLAYER_RADIUS
	var my_body := {}
	for p in _lerped("players"):
		var pos: Vector2 = p["position"]
		var color: Color = UI.ROLE_COLORS[ROLE_INDEX.get(p["role"], 0)]
		if p["downed"]:
			_downed(p, pos, r_player, color)
			continue
		if p["id"] == me and ability_aim != Vector2.ZERO:
			_ability_preview(pos, Tuning.ROLES[p["role"]]["ability"], p.get("ability_cooldown", 0.0) > 0.0)
		if p["id"] == me and aim.length() > Tuning.AIM_DEADZONE:
			var attack: Dictionary = Tuning.ROLES[p["role"]]["attack"]
			if attack.has("width_near"):
				_cone_guide(pos, aim.normalized(), attack["range"], attack["width_near"], attack["width_far"])
			else:
				_aim_guide(pos, aim.normalized(), attack.get("width", 4.0))
		var f: Vector2 = p["facing"]
		var tip := pos + f * (r_player + 9)
		draw_colored_polygon(PackedVector2Array([tip, pos + f.rotated(2.4) * r_player, pos + f.rotated(-2.4) * r_player]), color.lightened(0.3))
		if p.get("buffed", false):
			_buff_mark(pos, r_player)
		draw_circle(pos, r_player, color)
		draw_arc(pos, r_player, 0, TAU, 32, BODY_EDGE, 2.0)
		if p["id"] == me:
			my_body = {"pos": pos, "color": color}
		elif names.has(p["id"]):
			var font := ThemeDB.fallback_font
			var at := pos + Vector2(-60, r_player + 16)
			draw_string_outline(font, at, names[p["id"]], HORIZONTAL_ALIGNMENT_CENTER, 120, 13, 4, Color(0.08, 0.09, 0.12, 0.85))
			draw_string(font, at, names[p["id"]], HORIZONTAL_ALIGNMENT_CENTER, 120, 13, Color.WHITE)
			draw_arc(pos, r_player + 3, 0, TAU, 32, Color.WHITE, 2.0)

	for q in _lerped("projectiles"):
		_projectile(q)

	# Plants over the players and enemies inside them: they show through, dimmed.
	for poly in _covers:
		draw_colored_polygon(poly, Color(COVER_FILL, 0.55))
	for i in _leaves.size():
		var leaf := _leaves[i]
		draw_circle(Vector2(leaf.x, leaf.y), leaf.z, Color(COVER_LEAF[i % COVER_LEAF.size()], 0.6))
	_draw_sight(eye, seen)
	# Your own view stays clear: you always see yourself, even in the plants or shadow.
	if not my_body.is_empty() and (not _covers.is_empty() or _sight != null):
		draw_circle(my_body["pos"], r_player, Color(my_body["color"], 0.85))
		draw_arc(my_body["pos"], r_player + 3, 0, TAU, 32, Color.WHITE, 2.0)

	for e in _effects:
		if e["type"] == "shot":
			_shot(e)


# --- line of sight (ticket 25) ---------------------------------------------------

## Works out the visible area again once the player has moved a little.
func _update_sight(eye: Vector2) -> void:
	if _sight == null or eye.distance_to(_visible_from) < 6.0:
		return
	_visible_from = eye
	_visible = _sight.visible_polygon(eye, SIGHT_RADIUS)


func _in_sight(eye: Vector2, pos: Vector2) -> bool:
	if _sight == null:
		return true
	return eye.distance_to(pos) <= SIGHT_RADIUS and _sight.can_see(eye, pos)


## Dims everything outside the visible area (one shadow per gap between rays,
## so they never overlap).
func _draw_sight(eye: Vector2, seen: Rect2) -> void:
	if _sight == null or _visible.size() < 3:
		return
	var far := seen.size.length() + SIGHT_RADIUS
	for i in _visible.size():
		var a := _visible[i]
		var b := _visible[(i + 1) % _visible.size()]
		draw_colored_polygon(PackedVector2Array([a, b, eye + eye.direction_to(b) * far, eye + eye.direction_to(a) * far]), OUT_OF_SIGHT)


## Space and stars off the map, then each Area: its rim first (so only the part
## outside the joined ground stays visible), then the floors over all the rims,
## then the floor detail.
func _draw_map_ground(seen: Rect2) -> void:
	draw_rect(seen, VOID)
	for star in _stars:
		if seen.has_point(Vector2(star.x, star.y)):
			draw_circle(Vector2(star.x, star.y), star.z, Color(1, 1, 1, 0.25 + 0.12 * star.z))
	for a in _areas:
		var st: Dictionary = STYLES.get(a["style"], STYLES["open"])
		draw_polyline(a["closed"], st["rim"], st["rim_width"] * 2.0, true)
	for a in _areas:
		draw_colored_polygon(a["polygon"], a["floor"])
	for a in _areas:
		var detail: Color = STYLES.get(a["style"], STYLES["open"])["detail"]
		for d: Vector3 in a["details"]:
			if seen.has_point(Vector2(d.x, d.y)):
				draw_circle(Vector2(d.x, d.y), d.z, detail)
		for t: Rect2 in a["tiles"]:
			if seen.intersects(t):
				draw_rect(t.grow(-3.0), detail, false, 2.0)
				draw_circle(t.position + Vector2(8, 8), 2.0, detail.lightened(0.15))
		if not a["rings"].is_empty():
			for r: float in a["rings"]["radii"]:
				draw_arc(a["rings"]["center"], r, 0, TAU, 48, detail, 3.0)


func _outline(poly: PackedVector2Array, color: Color, width: float) -> void:
	var closed := poly.duplicate()
	closed.append(poly[0])
	draw_polyline(closed, color, width, true)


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


## The Support/Tank's slash: a crescent wave flung out by a sword swing (no
## sword drawn). It flies from the player to its reach, bulging forward with
## thin trailing tips, tilted a little toward the side the swing came from
## (way alternates), with two fainter echoes behind it. It widens as it flies
## (the attack is a cone) and dims as it weakens, fading out at the end.
func _slash_wave(e: Dictionary, t: float) -> void:
	var origin: Vector2 = e["from"]
	var dir: Vector2 = (e["direction"] as Vector2).rotated(0.18 * e.get("way", 1.0))
	var side := dir.orthogonal()
	var reach: float = e.get("shown", e["range"])
	var flight := minf(t / 0.65, 1.0)
	var d := Tuning.PLAYER_RADIUS + 4.0 + (reach - Tuning.PLAYER_RADIUS - 4.0) * (1.0 - pow(1.0 - flight, 2.0))
	var k: float = clampf(d / e["range"], 0.0, 1.0)
	var width: float = lerpf(e["width_near"], e["width_far"], k)
	var alpha := (1.0 if t < 0.65 else (1.0 - t) / 0.35) * lerpf(1.0, 0.55, k)
	for echo in [2, 1, 0]:
		var back: float = echo * 16.0
		if d - back < Tuning.PLAYER_RADIUS:
			continue
		var a: float = alpha * (1.0 if echo == 0 else 0.35 / echo)
		_crescent(origin + (e["direction"] as Vector2) * (d - back), dir, side, width, 1.0 + 0.8 * float(echo == 0), Color(UI.ROLE_COLORS[1].lightened(0.2), 0.55 * a))
		if echo == 0:
			_crescent(origin + (e["direction"] as Vector2) * d, dir, side, width * 0.9, 0.55, Color(BLADE, a))


## A crescent centered at center, bowed toward dir: thickest in the middle,
## tapering to points at its two tips. thick scales its thickness.
func _crescent(center: Vector2, dir: Vector2, side: Vector2, width: float, thick: float, color: Color) -> void:
	var outer := PackedVector2Array()
	var inner := PackedVector2Array()
	for i in 17:
		var k := -1.0 + 2.0 * i / 16.0
		var lateral := side * (k * width / 2.0)
		var bow := (1.0 - k * k) * 16.0
		outer.append(center + dir * bow + lateral)
		inner.append(center + dir * (bow - (1.0 - k * k) * 12.0 * thick - 0.5) + lateral)
	inner.reverse()
	outer.append_array(inner)
	draw_colored_polygon(outer, color)


## The Support/Tank's aim guide: the widening cone its slash covers, fading out.
func _cone_guide(pos: Vector2, dir: Vector2, reach: float, near: float, far: float) -> void:
	var side := dir.orthogonal()
	var start := pos + dir * (Tuning.PLAYER_RADIUS + 6.0)
	var end := pos + dir * reach
	var a := Color(1, 1, 1, 0.16)
	var b := Color(1, 1, 1, 0.03)
	draw_polygon(PackedVector2Array([start + side * near / 2.0, end + side * far / 2.0, end - side * far / 2.0, start - side * near / 2.0]),
		PackedColorArray([a, b, b, a]))


## Where the aimed ability will land, while its stick is held out: the blast's
## circle at the aimed spot, the shield bash's cone, or the heal zone's spot.
## Dimmed while the ability is cooling down (releasing then does nothing).
func _ability_preview(pos: Vector2, ability: String, cooling: bool) -> void:
	var dir := ability_aim.normalized()
	var a := 0.35 if cooling else 1.0
	match ability:
		"blast":
			var b: Dictionary = Tuning.ABILITIES["blast"]
			var at: Vector2 = pos + dir * b["range"] * ability_aim.length()
			draw_line(pos, at, Color(1, 1, 1, 0.25 * a), 2.0)
			draw_circle(at, b["radius"], Color(UI.ROLE_COLORS[0], 0.18 * a))
			draw_arc(at, b["radius"], 0, TAU, 48, Color(UI.ROLE_COLORS[0], 0.9 * a), 3.0)
		"stun_shot":
			var s: Dictionary = Tuning.ABILITIES["stun_shot"]
			var mid := dir.angle()
			var half := deg_to_rad(s["angle"]) / 2.0
			var pts := PackedVector2Array([pos])
			for i in 17:
				pts.append(pos + Vector2.from_angle(mid - half + 2.0 * half * i / 16.0) * s["range"])
			draw_colored_polygon(pts, Color(UI.ROLE_COLORS[1], 0.16 * a))
			draw_arc(pos, s["range"], mid - half, mid + half, 24, Color(UI.ROLE_COLORS[1], 0.9 * a), 3.0)
		"heal_zone":
			var z: Dictionary = Tuning.ABILITIES["heal_zone"]
			var at: Vector2 = pos + dir * z["throw_range"] * ability_aim.length()
			draw_line(pos, at, Color(1, 1, 1, 0.25 * a), 2.0)
			draw_circle(at, z["radius"], Color(UI.ROLE_COLORS[2], 0.16 * a))
			draw_arc(at, z["radius"], 0, TAU, 48, Color(UI.ROLE_COLORS[2], 0.9 * a), 3.0)


## A short bright streak flying from the shooter to where the shot stopped,
## then a small spark if it hit an enemy. The Healer's bolts are thinner and green-white.
func _shot(e: Dictionary) -> void:
	var from: Vector2 = e["from"]
	var to: Vector2 = e["to"]
	var dist := from.distance_to(to)
	if e["age"] < e["travel"] and dist > 0.0:
		var dir := (to - from) / dist
		var head := minf(e["age"] * TRACER_SPEED + TRACER_LENGTH * 0.5, dist)
		var tail := maxf(head - TRACER_LENGTH, 0.0)
		if e.get("healer", false):
			draw_line(from + dir * tail, from + dir * head, Color(UI.ROLE_COLORS[2], 0.35), 5.0)
			draw_line(from + dir * tail, from + dir * head, HEALER_BOLT, 2.0)
			return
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


## A Beacon: a dashed ring showing where to stand, a pylon in the middle, a
## ring filling while someone uses it, and a bright glow once it holds the Checkpoint.
func _beacon(b: Dictionary) -> void:
	var pos: Vector2 = b["position"]
	var reach: float = Tuning.BEACON["radius"]
	var active: bool = b.get("active", false)
	var c := BEACON_ACTIVE if active else BEACON_IDLE
	draw_circle(pos, reach, Color(c, 0.10 if active else 0.06))
	for i in 24:
		var a := TAU * i / 24.0 + Time.get_ticks_msec() / 3000.0
		draw_arc(pos, reach, a, a + TAU / 48.0, 4, Color(c, 0.7), 3.0)
	var pulse := 0.5 + 0.5 * sin(Time.get_ticks_msec() / 400.0)
	if active:
		draw_circle(pos, 24.0 + 6.0 * pulse, Color(c, 0.25))
	var pylon := PackedVector2Array([pos + Vector2(0, -26), pos + Vector2(12, 0), pos + Vector2(0, 14), pos + Vector2(-12, 0)])
	draw_colored_polygon(pylon, Color("e9f6ff") if active else Color("b8c7d6"))
	draw_polyline(PackedVector2Array([pylon[0], pylon[1], pylon[2], pylon[3], pylon[0]]), Color(c.darkened(0.4), 0.9), 2.0)
	draw_circle(pos + Vector2(0, -6), 4.0, Color(c, 0.6 + 0.4 * pulse))
	var progress: float = b.get("progress", 0.0)
	if progress > 0.0:
		draw_arc(pos, reach - 8.0, -PI / 2, -PI / 2 + TAU * progress, 48, Color.WHITE, 5.0)


## A charge coming: a red band from the boss toward where it will dash, with an arrowhead.
func _telegraph(t: Dictionary) -> void:
	if t.get("type") != "line":
		return
	var from: Vector2 = t["from"]
	var to: Vector2 = t["to"]
	if from.distance_to(to) < 1.0:
		return
	var dir := from.direction_to(to)
	var side: Vector2 = dir.orthogonal() * float(t["width"]) / 2.0
	var pulse := 0.5 + 0.5 * sin(Time.get_ticks_msec() / 90.0)
	draw_colored_polygon(PackedVector2Array([from + side, to + side, to - side, from - side]), Color(DANGER, 0.16 + 0.12 * pulse))
	draw_polyline(PackedVector2Array([from + side, to + side, to - side, from - side, from + side]), Color(DANGER, 0.8), 2.5)
	draw_colored_polygon(PackedVector2Array([to + dir * 30.0, to + side * 1.4, to - side * 1.4]), Color(DANGER, 0.6))


## Just woke (spotted a player): a red "!" popping up above the enemy.
func _alert_mark(pos: Vector2, radius: float, left: float) -> void:
	var pop := 1.0 + 0.4 * clampf((left - 0.7) / 0.2, 0.0, 1.0)
	var top := pos + Vector2(0, -radius - 26.0)
	draw_circle(top + Vector2(0, 6), 13.0 * pop, Color(DANGER, 0.9))
	draw_line(top, top + Vector2(0, 8) * pop, Color.WHITE, 4.0)
	draw_circle(top + Vector2(0, 12.5 * pop), 2.2, Color.WHITE)


## A glob: an acid-yellow blob with a short trail. A lob: a shadow sliding
## along the ground, the shot arcing above it, and its landing spot marked
## with a red circle that fills as it falls.
func _projectile(q: Dictionary) -> void:
	var pos: Vector2 = q["position"]
	if q["kind"] == "slam":
		# The boss's slam: the circle fills, then it lands.
		var t: float = q.get("progress", 0.0)
		var splash: float = q.get("splash", 100.0)
		draw_circle(q["to"], splash, Color(DANGER, 0.14 + 0.22 * t))
		draw_arc(q["to"], splash, 0, TAU, 48, Color(DANGER, 0.95), 3.5)
		draw_circle(q["to"], splash * t, Color(DANGER, 0.25))
		return
	if q["kind"] == "lob":
		var t: float = q.get("progress", 0.0)
		var to: Vector2 = q["to"]
		var splash: float = q.get("splash", 50.0)
		draw_circle(to, splash, Color(DANGER, 0.12 + 0.18 * t))
		draw_arc(to, splash, 0, TAU, 32, Color(DANGER, 0.9), 2.5)
		draw_arc(to, splash * t, 0, TAU, 32, Color(DANGER, 0.6), 2.0)
		draw_circle(pos, 9.0, Color(0, 0, 0, 0.25))
		var lifted := pos + Vector2(0, -sin(PI * t) * 70.0)
		draw_circle(lifted, 10.0, LOB_SHOT)
		draw_arc(lifted, 10.0, 0, TAU, 16, BODY_EDGE, 2.0)
		return
	draw_circle(pos, 8.0, GLOB)
	draw_arc(pos, 8.0, 0, TAU, 16, Color(GLOB.darkened(0.5), 0.9), 2.0)


## Stunned: a Support-blue ring with three dots circling it.
func _stun_mark(pos: Vector2, radius: float) -> void:
	var c := UI.ROLE_COLORS[1]
	draw_arc(pos, radius + 4.0, 0, TAU, 24, Color(c, 0.9), 2.0)
	var spin := Time.get_ticks_msec() / 250.0
	for i in 3:
		draw_circle(pos + Vector2.from_angle(spin + TAU * i / 3.0) * (radius + 4.0), 3.0, Color.WHITE)
