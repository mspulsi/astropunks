extends "res://tests/case.gd"
## Line of sight for players (ticket 25): the visibility query the view uses.
## Rock (Solid Barriers) and the map's edge block sight; water (Gap) and plants
## (Cover) do not.

const Sight := preload("res://level/sight.gd")


static func _box(x0: float, y0: float, x1: float, y1: float) -> Array:
	return [Vector2(x0, y0), Vector2(x1, y0), Vector2(x1, y1), Vector2(x0, y1)]


## A 2000 x 2000 field with a rock wall to the east (x 200..240), water to the
## west (x -240..-200) and plants to the north (y -240..-200).
func _map() -> Dictionary:
	return {"areas": [{"name": "Field", "style": "open", "points": _box(-1000, -1000, 1000, 1000)}],
		"barriers": [
			{"kind": "solid", "points": _box(200, -100, 240, 100)},
			{"kind": "gap", "points": _box(-240, -100, -200, 100)},
			{"kind": "cover", "points": _box(-100, -240, 100, -200)},
		]}


func test_rock_blocks_sight_but_water_and_plants_do_not() -> void:
	var sight := Sight.new(_map())
	check(not sight.can_see(Vector2.ZERO, Vector2(400, 0)), "behind the rock is hidden")
	check(sight.can_see(Vector2.ZERO, Vector2(-400, 0)), "across the water is visible")
	check(sight.can_see(Vector2.ZERO, Vector2(0, -400)), "through the plants is visible")
	check(sight.can_see(Vector2.ZERO, Vector2(400, 300)), "past the rock's end is visible")


func test_the_edge_of_the_map_blocks_sight() -> void:
	# An L: two arms with the corner square between them off the map.
	var map := {"areas": [
		{"name": "Hall", "style": "interior", "points": _box(0, 0, 1000, 200)},
		{"name": "Wing", "style": "interior", "points": _box(0, 0, 200, 1000)}]}
	var sight := Sight.new(map)
	check(sight.can_see(Vector2(100, 100), Vector2(900, 100)), "down the hall")
	check(not sight.can_see(Vector2(600, 100), Vector2(100, 600)), "not round the corner")


func test_the_visible_area_stops_at_rock() -> void:
	var sight := Sight.new(_map())
	var area := sight.visible_polygon(Vector2.ZERO, 700.0)
	check(area.size() >= 8, "a polygon around the player")
	check(Geometry2D.is_point_in_polygon(Vector2(150, 0), area), "in front of the rock is inside it")
	check(not Geometry2D.is_point_in_polygon(Vector2(400, 0), area), "behind the rock is outside it")
	check(Geometry2D.is_point_in_polygon(Vector2(-400, 0), area), "across the water is inside it")
	check(Geometry2D.is_point_in_polygon(Vector2(0, -400), area), "past the plants is inside it")
	check(not Geometry2D.is_point_in_polygon(Vector2(0, 730), area), "nor does it reach beyond the radius")
	check(Geometry2D.is_point_in_polygon(Vector2(0, 600), area), "but it does within the radius")


func test_the_visible_area_stays_within_the_map() -> void:
	var map := {"areas": [{"name": "Room", "style": "interior", "points": _box(-300, -300, 300, 300)}]}
	var sight := Sight.new(map)
	var area := sight.visible_polygon(Vector2.ZERO, 700.0)
	for p in area:
		check(absf(p.x) <= 300.5 and absf(p.y) <= 300.5, "every point of the visible area is inside the room (%s)" % p)


func test_a_map_without_rock_hides_nothing_within_reach() -> void:
	var sight := Sight.new({"areas": [{"name": "Field", "style": "open", "points": _box(-2000, -2000, 2000, 2000)}]})
	check(sight.can_see(Vector2.ZERO, Vector2(600, 0)), "open ground")
	var area := sight.visible_polygon(Vector2.ZERO, 500.0)
	check(Geometry2D.is_point_in_polygon(Vector2(0, 490), area) and Geometry2D.is_point_in_polygon(Vector2(-490, 0), area), "a full circle")
