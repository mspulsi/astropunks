extends RefCounted
## Outpost: the first test map (ticket 16, ADR 0006). A journey up the screen
## (south to north; maps progress upward, per the spec's Further Notes)
## through Areas that each look and play differently: a landing clearing with
## lakes, a station walked through as corridors and rooms (with a side room
## and two tunnels out), an alien forest of trunks and undergrowth, and a round
## boss arena at the end (empty until ticket 18).
## Hand-edited data; the Simulation reads it and the view draws it.
##
## Map format (plain Variants, no rendering dependency):
##   start: Vector2      where the Party starts
##   areas: [{name, style, points: [Vector2]}]
##                       the map's ground: each Area is a shaped piece of it and
##                       the ground is all of them joined (overlap neighbours a
##                       little where they connect). Off the ground is off the
##                       map, and its edge works like a Solid Barrier. Where
##                       Areas overlap, the first listed names the spot. Several
##                       pieces can share a name. style sets the look:
##                       "open" (outdoor ground), "interior" (station floors and
##                       walls), "forest" or "arena".
##   barriers: [{kind: "solid" | "gap" | "cover", points: [Vector2]}]
##                       simple polygons (convex or not, no self-crossing)
##   groups: [{area, at, enemies: {kind: count}, per_extra_player: {kind: extra
##            per extra player, rounded down}, group (entries sharing a name wake
##            together; default: each its own), awake (starts hunting the Party)}]
##                       enemies waiting in their Areas from the start (ticket 24);
##                       a map with groups has no waves, and is won when all are beaten
##   beacons: [{name, at}]  where the Party saves a Checkpoint (ticket 26)
##   spawns: [Vector2]   where waves come from on a map without groups (the nearest
##                       one far enough from the Party)

const MAP := {
	"start": Vector2(0, 1400),
	"areas": [
		{"name": "Airlock", "style": "interior", "points": [Vector2(-60, 700), Vector2(-60, 290), Vector2(60, 290), Vector2(60, 700)]},
		{"name": "Station Hub", "style": "interior", "points": [Vector2(-250, 300), Vector2(-250, -100), Vector2(250, -100), Vector2(250, 300)]},
		{"name": "Storage", "style": "interior", "points": [Vector2(-640, 160), Vector2(-640, 40), Vector2(-240, 40), Vector2(-240, 160)]},
		{"name": "Storage", "style": "interior", "points": [Vector2(-950, 400), Vector2(-950, -100), Vector2(-630, -100), Vector2(-630, 400)]},
		{"name": "Service Tunnel", "style": "interior", "points": [Vector2(-200, -90), Vector2(-200, -560), Vector2(-90, -560), Vector2(-90, -90)]},
		{"name": "Service Tunnel", "style": "interior", "points": [Vector2(90, -90), Vector2(90, -560), Vector2(200, -560), Vector2(200, -90)]},
		{"name": "Forest Path", "style": "forest", "points": [Vector2(-80, -1440), Vector2(-80, -1560), Vector2(80, -1560), Vector2(80, -1440)]},
		{"name": "Boss Arena", "style": "arena", "points": [Vector2(0, -2340), Vector2(104, -2326), Vector2(200, -2286), Vector2(283, -2223), Vector2(346, -2140), Vector2(386, -2044), Vector2(400, -1940), Vector2(386, -1836), Vector2(346, -1740), Vector2(283, -1657), Vector2(200, -1594), Vector2(104, -1554), Vector2(0, -1540), Vector2(-104, -1554), Vector2(-200, -1594), Vector2(-283, -1657), Vector2(-346, -1740), Vector2(-386, -1836), Vector2(-400, -1940), Vector2(-386, -2044), Vector2(-346, -2140), Vector2(-283, -2223), Vector2(-200, -2286), Vector2(-104, -2326)]},
		{"name": "Landing Clearing", "style": "open", "points": [Vector2(-300, 1800), Vector2(-650, 1650), Vector2(-800, 1300), Vector2(-700, 950), Vector2(-400, 700), Vector2(-120, 650), Vector2(120, 650), Vector2(450, 720), Vector2(700, 1000), Vector2(720, 1400), Vector2(450, 1700)]},
		{"name": "Alien Forest", "style": "forest", "points": [Vector2(-420, -500), Vector2(-720, -650), Vector2(-820, -1000), Vector2(-700, -1350), Vector2(-350, -1500), Vector2(0, -1460), Vector2(350, -1500), Vector2(700, -1300), Vector2(800, -950), Vector2(700, -620), Vector2(420, -500), Vector2(0, -480)]},
	],
	"barriers": [
		# Landing Clearing: two lakes, a few rocks, a thicket
		{"kind": "gap", "points": [Vector2(-450, 1300), Vector2(-520, 1100), Vector2(-380, 950), Vector2(-230, 1050), Vector2(-250, 1250)]},
		{"kind": "gap", "points": [Vector2(250, 1350), Vector2(220, 1150), Vector2(380, 1050), Vector2(520, 1200), Vector2(450, 1400)]},
		{"kind": "solid", "points": [Vector2(420, 950), Vector2(380, 860), Vector2(480, 820), Vector2(540, 900)]},
		{"kind": "solid", "points": [Vector2(-500, 1550), Vector2(-560, 1450), Vector2(-460, 1400), Vector2(-400, 1490)]},
		{"kind": "cover", "points": [Vector2(-150, 1650), Vector2(-200, 1550), Vector2(-50, 1500), Vector2(0, 1600)]},
		{"kind": "cover", "points": [Vector2(-250, 900), Vector2(-280, 800), Vector2(-150, 760), Vector2(-120, 860)]},
		# Station Hub: pillars to fight around
		{"kind": "solid", "points": [Vector2(-130, 180), Vector2(-130, 120), Vector2(-70, 120), Vector2(-70, 180)]},
		{"kind": "solid", "points": [Vector2(70, 20), Vector2(70, -40), Vector2(130, -40), Vector2(130, 20)]},
		{"kind": "solid", "points": [Vector2(70, 180), Vector2(70, 120), Vector2(130, 120), Vector2(130, 180)]},
		# Storage: crates
		{"kind": "solid", "points": [Vector2(-900, 350), Vector2(-900, 250), Vector2(-820, 250), Vector2(-820, 350)]},
		{"kind": "solid", "points": [Vector2(-760, 0), Vector2(-760, -60), Vector2(-700, -60), Vector2(-700, 0)]},
		{"kind": "solid", "points": [Vector2(-760, 230), Vector2(-760, 170), Vector2(-700, 170), Vector2(-700, 230)]},
		# Alien Forest: trunks and thick undergrowth
		{"kind": "solid", "points": [Vector2(-400, -732), Vector2(-377, -723), Vector2(-368, -700), Vector2(-377, -677), Vector2(-400, -668), Vector2(-423, -677), Vector2(-432, -700), Vector2(-423, -723)]},
		{"kind": "solid", "points": [Vector2(-150, -886), Vector2(-125, -875), Vector2(-114, -850), Vector2(-125, -825), Vector2(-150, -814), Vector2(-175, -825), Vector2(-186, -850), Vector2(-175, -875)]},
		{"kind": "solid", "points": [Vector2(300, -680), Vector2(321, -671), Vector2(330, -650), Vector2(321, -629), Vector2(300, -620), Vector2(279, -629), Vector2(270, -650), Vector2(279, -671)]},
		{"kind": "solid", "points": [Vector2(350, -1040), Vector2(378, -1028), Vector2(390, -1000), Vector2(378, -972), Vector2(350, -960), Vector2(322, -972), Vector2(310, -1000), Vector2(322, -1028)]},
		{"kind": "solid", "points": [Vector2(-450, -1184), Vector2(-426, -1174), Vector2(-416, -1150), Vector2(-426, -1126), Vector2(-450, -1116), Vector2(-474, -1126), Vector2(-484, -1150), Vector2(-474, -1174)]},
		{"kind": "solid", "points": [Vector2(100, -1288), Vector2(127, -1277), Vector2(138, -1250), Vector2(127, -1223), Vector2(100, -1212), Vector2(73, -1223), Vector2(62, -1250), Vector2(73, -1277)]},
		{"kind": "solid", "points": [Vector2(600, -932), Vector2(623, -923), Vector2(632, -900), Vector2(623, -877), Vector2(600, -868), Vector2(577, -877), Vector2(568, -900), Vector2(577, -923)]},
		{"kind": "solid", "points": [Vector2(-150, -1230), Vector2(-129, -1221), Vector2(-120, -1200), Vector2(-129, -1179), Vector2(-150, -1170), Vector2(-171, -1179), Vector2(-180, -1200), Vector2(-171, -1221)]},
		{"kind": "cover", "points": [Vector2(-650, -750), Vector2(-700, -950), Vector2(-520, -1000), Vector2(-480, -800)]},
		{"kind": "cover", "points": [Vector2(-100, -1000), Vector2(-60, -1150), Vector2(150, -1120), Vector2(120, -980)]},
		{"kind": "cover", "points": [Vector2(450, -700), Vector2(420, -850), Vector2(600, -880), Vector2(640, -720)]},
		{"kind": "cover", "points": [Vector2(350, -1300), Vector2(300, -1420), Vector2(480, -1440), Vector2(520, -1320)]},
		{"kind": "cover", "points": [Vector2(-150, -560), Vector2(-180, -680), Vector2(-20, -700), Vector2(0, -580)]},
		{"kind": "gap", "points": [Vector2(500, -1100), Vector2(470, -1220), Vector2(600, -1260), Vector2(660, -1150), Vector2(600, -1080)]},
		# Boss Arena: four pillars
		{"kind": "solid", "points": [Vector2(0, -2188), Vector2(20, -2180), Vector2(28, -2160), Vector2(20, -2140), Vector2(0, -2132), Vector2(-20, -2140), Vector2(-28, -2160), Vector2(-20, -2180)]},
		{"kind": "solid", "points": [Vector2(0, -1748), Vector2(20, -1740), Vector2(28, -1720), Vector2(20, -1700), Vector2(0, -1692), Vector2(-20, -1700), Vector2(-28, -1720), Vector2(-20, -1740)]},
		{"kind": "solid", "points": [Vector2(220, -1968), Vector2(240, -1960), Vector2(248, -1940), Vector2(240, -1920), Vector2(220, -1912), Vector2(200, -1920), Vector2(192, -1940), Vector2(200, -1960)]},
		{"kind": "solid", "points": [Vector2(-220, -1968), Vector2(-200, -1960), Vector2(-192, -1940), Vector2(-200, -1920), Vector2(-220, -1912), Vector2(-240, -1920), Vector2(-248, -1940), Vector2(-240, -1960)]},
	],
	# Beacons (ticket 26): stand at one in a quiet moment to save a Checkpoint.
	"beacons": [
		{"name": "Airlock Beacon", "at": Vector2(150, 800)},
		{"name": "Forest Beacon", "at": Vector2(220, -1380)},
	],
	"groups": [
		{"area": "Landing Clearing", "at": Vector2(-300, 820), "enemies": {"grunt": 2}, "per_extra_player": {"grunt": 0.5}},
		{"area": "Station Hub", "at": Vector2(0, 60), "enemies": {"grunt": 3}, "per_extra_player": {"grunt": 0.5}},
		{"area": "Storage", "at": Vector2(-790, 150), "enemies": {"grunt": 2, "armored": 1}, "per_extra_player": {"grunt": 0.5}},
		{"area": "Service Tunnel", "at": Vector2(-145, -380), "enemies": {"grunt": 1}},
		{"area": "Service Tunnel", "at": Vector2(145, -380), "enemies": {"grunt": 1}},
		{"area": "Alien Forest", "at": Vector2(-450, -900), "enemies": {"grunt": 2, "armored": 1}, "per_extra_player": {"grunt": 0.5}},
		{"area": "Alien Forest", "at": Vector2(420, -780), "enemies": {"grunt": 2}, "per_extra_player": {"grunt": 0.5}},
		{"area": "Alien Forest", "at": Vector2(-60, -1320), "enemies": {"grunt": 2, "armored": 1}, "per_extra_player": {"grunt": 0.5, "armored": 0.25}},
		# Stand-in for the boss (ticket 18).
		{"area": "Boss Arena", "at": Vector2(0, -1940), "enemies": {"grunt": 3, "armored": 2}, "per_extra_player": {"grunt": 0.5, "armored": 0.25}},
	],
	"spawns": [
		Vector2(-100, 900), Vector2(0, 100), Vector2(-800, 150), Vector2(-145, -320), Vector2(145, -320),
		Vector2(0, -900), Vector2(-500, -1100), Vector2(500, -1000), Vector2(0, -1940),
	],
}
