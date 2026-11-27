extends RefCounted
## Outpost: the first test map (ticket 16, ADR 0006). A journey west to east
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
##   spawns: [Vector2]   where waves come from (the nearest one far enough
##                       from the Party), until enemies are placed in Areas (ticket 24)

const MAP := {
	"start": Vector2(-1400, 0),
	"areas": [
		{"name": "Airlock", "style": "interior", "points": [Vector2(-700, -60), Vector2(-290, -60), Vector2(-290, 60), Vector2(-700, 60)]},
		{"name": "Station Hub", "style": "interior", "points": [Vector2(-300, -250), Vector2(100, -250), Vector2(100, 250), Vector2(-300, 250)]},
		{"name": "Storage", "style": "interior", "points": [Vector2(-160, -640), Vector2(-40, -640), Vector2(-40, -240), Vector2(-160, -240)]},
		{"name": "Storage", "style": "interior", "points": [Vector2(-400, -950), Vector2(100, -950), Vector2(100, -630), Vector2(-400, -630)]},
		{"name": "Service Tunnel", "style": "interior", "points": [Vector2(90, -200), Vector2(560, -200), Vector2(560, -90), Vector2(90, -90)]},
		{"name": "Service Tunnel", "style": "interior", "points": [Vector2(90, 90), Vector2(560, 90), Vector2(560, 200), Vector2(90, 200)]},
		{"name": "Forest Path", "style": "forest", "points": [Vector2(1440, -80), Vector2(1560, -80), Vector2(1560, 80), Vector2(1440, 80)]},
		{"name": "Boss Arena", "style": "arena", "points": [Vector2(2340, 0), Vector2(2326, 104), Vector2(2286, 200), Vector2(2223, 283), Vector2(2140, 346), Vector2(2044, 386), Vector2(1940, 400), Vector2(1836, 386), Vector2(1740, 346), Vector2(1657, 283), Vector2(1594, 200), Vector2(1554, 104), Vector2(1540, 0), Vector2(1554, -104), Vector2(1594, -200), Vector2(1657, -283), Vector2(1740, -346), Vector2(1836, -386), Vector2(1940, -400), Vector2(2044, -386), Vector2(2140, -346), Vector2(2223, -283), Vector2(2286, -200), Vector2(2326, -104)]},
		{"name": "Landing Clearing", "style": "open", "points": [Vector2(-1800, -300), Vector2(-1650, -650), Vector2(-1300, -800), Vector2(-950, -700), Vector2(-700, -400), Vector2(-650, -120), Vector2(-650, 120), Vector2(-720, 450), Vector2(-1000, 700), Vector2(-1400, 720), Vector2(-1700, 450)]},
		{"name": "Alien Forest", "style": "forest", "points": [Vector2(500, -420), Vector2(650, -720), Vector2(1000, -820), Vector2(1350, -700), Vector2(1500, -350), Vector2(1460, 0), Vector2(1500, 350), Vector2(1300, 700), Vector2(950, 800), Vector2(620, 700), Vector2(500, 420), Vector2(480, 0)]},
	],
	"barriers": [
		# Landing Clearing: two lakes, a few rocks, a thicket
		{"kind": "gap", "points": [Vector2(-1300, -450), Vector2(-1100, -520), Vector2(-950, -380), Vector2(-1050, -230), Vector2(-1250, -250)]},
		{"kind": "gap", "points": [Vector2(-1350, 250), Vector2(-1150, 220), Vector2(-1050, 380), Vector2(-1200, 520), Vector2(-1400, 450)]},
		{"kind": "solid", "points": [Vector2(-950, 420), Vector2(-860, 380), Vector2(-820, 480), Vector2(-900, 540)]},
		{"kind": "solid", "points": [Vector2(-1550, -500), Vector2(-1450, -560), Vector2(-1400, -460), Vector2(-1490, -400)]},
		{"kind": "cover", "points": [Vector2(-1650, -150), Vector2(-1550, -200), Vector2(-1500, -50), Vector2(-1600, 0)]},
		{"kind": "cover", "points": [Vector2(-900, -250), Vector2(-800, -280), Vector2(-760, -150), Vector2(-860, -120)]},
		# Station Hub: pillars to fight around
		{"kind": "solid", "points": [Vector2(-180, -130), Vector2(-120, -130), Vector2(-120, -70), Vector2(-180, -70)]},
		{"kind": "solid", "points": [Vector2(-20, 70), Vector2(40, 70), Vector2(40, 130), Vector2(-20, 130)]},
		{"kind": "solid", "points": [Vector2(-180, 70), Vector2(-120, 70), Vector2(-120, 130), Vector2(-180, 130)]},
		# Storage: crates
		{"kind": "solid", "points": [Vector2(-350, -900), Vector2(-250, -900), Vector2(-250, -820), Vector2(-350, -820)]},
		{"kind": "solid", "points": [Vector2(0, -760), Vector2(60, -760), Vector2(60, -700), Vector2(0, -700)]},
		{"kind": "solid", "points": [Vector2(-230, -760), Vector2(-170, -760), Vector2(-170, -700), Vector2(-230, -700)]},
		# Alien Forest: trunks and thick undergrowth
		{"kind": "solid", "points": [Vector2(732, -400), Vector2(723, -377), Vector2(700, -368), Vector2(677, -377), Vector2(668, -400), Vector2(677, -423), Vector2(700, -432), Vector2(723, -423)]},
		{"kind": "solid", "points": [Vector2(886, -150), Vector2(875, -125), Vector2(850, -114), Vector2(825, -125), Vector2(814, -150), Vector2(825, -175), Vector2(850, -186), Vector2(875, -175)]},
		{"kind": "solid", "points": [Vector2(680, 300), Vector2(671, 321), Vector2(650, 330), Vector2(629, 321), Vector2(620, 300), Vector2(629, 279), Vector2(650, 270), Vector2(671, 279)]},
		{"kind": "solid", "points": [Vector2(1040, 350), Vector2(1028, 378), Vector2(1000, 390), Vector2(972, 378), Vector2(960, 350), Vector2(972, 322), Vector2(1000, 310), Vector2(1028, 322)]},
		{"kind": "solid", "points": [Vector2(1184, -450), Vector2(1174, -426), Vector2(1150, -416), Vector2(1126, -426), Vector2(1116, -450), Vector2(1126, -474), Vector2(1150, -484), Vector2(1174, -474)]},
		{"kind": "solid", "points": [Vector2(1288, 100), Vector2(1277, 127), Vector2(1250, 138), Vector2(1223, 127), Vector2(1212, 100), Vector2(1223, 73), Vector2(1250, 62), Vector2(1277, 73)]},
		{"kind": "solid", "points": [Vector2(932, 600), Vector2(923, 623), Vector2(900, 632), Vector2(877, 623), Vector2(868, 600), Vector2(877, 577), Vector2(900, 568), Vector2(923, 577)]},
		{"kind": "solid", "points": [Vector2(1230, -150), Vector2(1221, -129), Vector2(1200, -120), Vector2(1179, -129), Vector2(1170, -150), Vector2(1179, -171), Vector2(1200, -180), Vector2(1221, -171)]},
		{"kind": "cover", "points": [Vector2(750, -650), Vector2(950, -700), Vector2(1000, -520), Vector2(800, -480)]},
		{"kind": "cover", "points": [Vector2(1000, -100), Vector2(1150, -60), Vector2(1120, 150), Vector2(980, 120)]},
		{"kind": "cover", "points": [Vector2(700, 450), Vector2(850, 420), Vector2(880, 600), Vector2(720, 640)]},
		{"kind": "cover", "points": [Vector2(1300, 350), Vector2(1420, 300), Vector2(1440, 480), Vector2(1320, 520)]},
		{"kind": "cover", "points": [Vector2(560, -150), Vector2(680, -180), Vector2(700, -20), Vector2(580, 0)]},
		{"kind": "gap", "points": [Vector2(1100, 500), Vector2(1220, 470), Vector2(1260, 600), Vector2(1150, 660), Vector2(1080, 600)]},
		# Boss Arena: four pillars
		{"kind": "solid", "points": [Vector2(2188, 0), Vector2(2180, 20), Vector2(2160, 28), Vector2(2140, 20), Vector2(2132, 0), Vector2(2140, -20), Vector2(2160, -28), Vector2(2180, -20)]},
		{"kind": "solid", "points": [Vector2(1748, 0), Vector2(1740, 20), Vector2(1720, 28), Vector2(1700, 20), Vector2(1692, 0), Vector2(1700, -20), Vector2(1720, -28), Vector2(1740, -20)]},
		{"kind": "solid", "points": [Vector2(1968, 220), Vector2(1960, 240), Vector2(1940, 248), Vector2(1920, 240), Vector2(1912, 220), Vector2(1920, 200), Vector2(1940, 192), Vector2(1960, 200)]},
		{"kind": "solid", "points": [Vector2(1968, -220), Vector2(1960, -200), Vector2(1940, -192), Vector2(1920, -200), Vector2(1912, -220), Vector2(1920, -240), Vector2(1940, -248), Vector2(1960, -240)]},
	],
	"spawns": [
		Vector2(-900, -100), Vector2(-100, 0), Vector2(-150, -800), Vector2(320, -145), Vector2(320, 145),
		Vector2(900, 0), Vector2(1100, -500), Vector2(1000, 500), Vector2(1940, 0),
	],
}
