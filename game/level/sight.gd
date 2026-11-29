extends RefCounted
## Line of sight for players (ticket 25): what a point can see past the map's
## sight blockers, which are Solid Barriers (rock, structures) and the edge of
## the ground (station walls, cliff drops). Water (Gap) and plants (Cover)
## do not block sight. Pure geometry, no rendering: the view uses it, and
## headless tests check it.
##
##   var sight := Sight.new(map)          # a map as in res://data/maps/outpost.gd
##   sight.can_see(a, b)                  # nothing blocks the line a -> b
##   sight.visible_polygon(origin, r)     # the area visible from origin within r

const Simulation := preload("res://sim/simulation.gd")
const UNIFORM_RAYS := 72  # rays spread round the circle besides those aimed at corners
const NUDGE := 0.0005  # radians either side of each corner, to see past it

var _a := PackedVector2Array()  # blocking edges: from _a[i] to _b[i]
var _b := PackedVector2Array()


func _init(map: Dictionary) -> void:
	var outlines: Array[PackedVector2Array] = []
	var holes: Array[PackedVector2Array] = []
	for area: Dictionary in map.get("areas", []):
		var joined: Array = Simulation.join_ground(outlines, holes, PackedVector2Array(area["points"]))
		outlines = joined[0]
		holes = joined[1]
	var blockers: Array[PackedVector2Array] = []
	blockers.append_array(outlines)
	blockers.append_array(holes)
	for b: Dictionary in map.get("barriers", []):
		if b["kind"] == "solid":
			blockers.append(PackedVector2Array(b["points"]))
	for poly in blockers:
		for i in poly.size():
			_a.append(poly[i])
			_b.append(poly[(i + 1) % poly.size()])


## True when no sight blocker crosses the line from a to b.
func can_see(a: Vector2, b: Vector2) -> bool:
	var box := Rect2(a, Vector2.ZERO).expand(b)
	for i in _a.size():
		if not box.intersects(Rect2(_a[i], Vector2.ZERO).expand(_b[i]), true):
			continue
		if Geometry2D.segment_intersects_segment(a, b, _a[i], _b[i]) != null:
			return false
	return true


## The area visible from origin out to radius, as a polygon (star-shaped round
## origin): rays to every nearby corner, nudged either side, and spread round
## the circle, each cut at the first blocker.
func visible_polygon(origin: Vector2, radius: float) -> PackedVector2Array:
	var near_a := PackedVector2Array()
	var near_b := PackedVector2Array()
	var angles := PackedFloat32Array()
	for i in _a.size():
		var c := Geometry2D.get_closest_point_to_segment(origin, _a[i], _b[i])
		if c.distance_to(origin) > radius:
			continue
		near_a.append(_a[i])
		near_b.append(_b[i])
		for corner in [_a[i], _b[i]]:
			if corner.distance_to(origin) <= radius:
				var ang: float = (corner - origin).angle()
				angles.append(ang - NUDGE)
				angles.append(ang + NUDGE)
	for k in UNIFORM_RAYS:
		angles.append(-PI + TAU * k / UNIFORM_RAYS)
	angles.sort()
	var out := PackedVector2Array()
	for ang in angles:
		var far := origin + Vector2.from_angle(ang) * radius
		var hit := far
		var best := radius
		for i in near_a.size():
			var p: Variant = Geometry2D.segment_intersects_segment(origin, far, near_a[i], near_b[i])
			if p != null:
				var d := origin.distance_to(p)
				if d < best:
					best = d
					hit = p
		out.append(hit)
	return out
