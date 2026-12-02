extends RefCounted
## Warden's Reach: the first full-length Level (ticket 27, layout agreed with the
## user 2026-11-29). Runs up the screen: a Crash Site with lakes; a fork through
## Canyon Pass (cliffs, chokepoints) or the Flooded Ruins (water channels, cover);
## the Research Station (lobby with a Beacon, labs, an optional Armory); the
## Overgrown Courtyard; a fork through the Greenhouse Dome (with an optional Seed
## Vault) or the Root Tunnels; the Ridge Approach with the last Beacon; and the
## Boss Arena with the Warden. Shapes were generated once with a script, then this
## file is the source: edit it by hand. Format: see res://data/maps/outpost.gd.

const MAP := {
	"start": Vector2(0, 3460),
	"areas": [
		{"name": "Flooded Ruins", "style": "open", "points": [Vector2(476, 3004), Vector2(614, 2758), Vector2(710, 2624), Vector2(530, 2496), Vector2(426, 2642), Vector2(284, 2896)]},
		{"name": "East Entrance", "style": "interior", "points": [Vector2(729, 1788), Vector2(636, 1561), Vector2(531, 1403), Vector2(389, 1497), Vector2(484, 1639), Vector2(571, 1852)]},
		{"name": "Armory", "style": "interior", "points": [Vector2(530, 1300), Vector2(920, 1300), Vector2(920, 1420), Vector2(530, 1420)]},
		{"name": "Armory", "style": "interior", "points": [Vector2(900, 1150), Vector2(1350, 1150), Vector2(1350, 1600), Vector2(900, 1600)]},
		{"name": "Lab Corridor", "style": "interior", "points": [Vector2(-70, 790), Vector2(70, 790), Vector2(70, 1160), Vector2(-70, 1160)]},
		{"name": "North Exit", "style": "interior", "points": [Vector2(-70, 190), Vector2(70, 190), Vector2(70, 460), Vector2(-70, 460)]},
		{"name": "Greenhouse Dome", "style": "forest", "points": [Vector2(-512, -353), Vector2(-592, -723), Vector2(-808, -677), Vector2(-728, -307)]},
		{"name": "Greenhouse Dome", "style": "forest", "points": [Vector2(-563, -1332), Vector2(-313, -1652), Vector2(-487, -1788), Vector2(-737, -1468)]},
		{"name": "Seed Vault", "style": "interior", "points": [Vector2(-1300, -1110), Vector2(-1150, -1110), Vector2(-1150, -990), Vector2(-1300, -990)]},
		{"name": "Seed Vault", "style": "interior", "points": [Vector2(-1650, -1250), Vector2(-1280, -1250), Vector2(-1280, -850), Vector2(-1650, -850)]},
		{"name": "Boss Path", "style": "arena", "points": [Vector2(-80, -2420), Vector2(80, -2420), Vector2(80, -2150), Vector2(-80, -2150)]},
		{"name": "Crash Site", "style": "open", "points": [Vector2(750, 3200), Vector2(714, 3338), Vector2(645, 3469), Vector2(522, 3577), Vector2(348, 3635), Vector2(169, 3654), Vector2(0, 3680), Vector2(-190, 3713), Vector2(-396, 3696), Vector2(-551, 3598), Vector2(-626, 3461), Vector2(-663, 3328), Vector2(-690, 3200), Vector2(-677, 3069), Vector2(-602, 2949), Vector2(-497, 2841), Vector2(-372, 2734), Vector2(-204, 2650), Vector2(0, 2640), Vector2(182, 2709), Vector2(324, 2795), Vector2(467, 2863), Vector2(621, 2941), Vector2(728, 3059)]},
		{"name": "Canyon Pass", "style": "open", "points": [Vector2(-268, 2895), Vector2(-526, 2386), Vector2(-355, 2048), Vector2(-535, 1729), Vector2(-352, 1588), Vector2(-528, 1412), Vector2(-785, 1711), Vector2(-605, 2052), Vector2(-774, 2414), Vector2(-492, 3005)]},
		{"name": "Flooded Ruins", "style": "open", "points": [Vector2(1154, 2200), Vector2(1135, 2373), Vector2(1046, 2512), Vector2(927, 2599), Vector2(815, 2686), Vector2(680, 2768), Vector2(526, 2756), Vector2(405, 2644), Vector2(319, 2508), Vector2(253, 2363), Vector2(234, 2200), Vector2(260, 2040), Vector2(301, 1877), Vector2(386, 1725), Vector2(530, 1659), Vector2(680, 1688), Vector2(810, 1729), Vector2(946, 1771), Vector2(1063, 1873), Vector2(1128, 2029)]},
		{"name": "Station Lobby", "style": "interior", "points": [Vector2(-550, 1150), Vector2(550, 1150), Vector2(550, 1600), Vector2(-550, 1600)]},
		{"name": "Lab Hall", "style": "interior", "points": [Vector2(-650, 450), Vector2(650, 450), Vector2(650, 800), Vector2(-650, 800)]},
		{"name": "Overgrown Courtyard", "style": "forest", "points": [Vector2(966, -150), Vector2(858, -32), Vector2(692, 58), Vector2(558, 151), Vector2(397, 256), Vector2(143, 316), Vector2(-137, 297), Vector2(-378, 237), Vector2(-589, 167), Vector2(-754, 77), Vector2(-836, -35), Vector2(-874, -150), Vector2(-908, -275), Vector2(-856, -407), Vector2(-647, -499), Vector2(-368, -526), Vector2(-119, -536), Vector2(124, -555), Vector2(386, -546), Vector2(616, -482), Vector2(793, -388), Vector2(929, -278)]},
		{"name": "Greenhouse Dome", "style": "forest", "points": [Vector2(-330, -1050), Vector2(-345, -939), Vector2(-388, -835), Vector2(-456, -746), Vector2(-545, -678), Vector2(-649, -635), Vector2(-760, -620), Vector2(-871, -635), Vector2(-975, -678), Vector2(-1064, -746), Vector2(-1132, -835), Vector2(-1175, -939), Vector2(-1190, -1050), Vector2(-1175, -1161), Vector2(-1132, -1265), Vector2(-1064, -1354), Vector2(-975, -1422), Vector2(-871, -1465), Vector2(-760, -1480), Vector2(-649, -1465), Vector2(-545, -1422), Vector2(-456, -1354), Vector2(-388, -1265), Vector2(-345, -1161)]},
		{"name": "Root Tunnels", "style": "interior", "points": [Vector2(682, -272), Vector2(915, -700), Vector2(695, -1050), Vector2(912, -1425), Vector2(485, -1757), Vector2(375, -1603), Vector2(728, -1375), Vector2(505, -1050), Vector2(725, -700), Vector2(518, -368)]},
		{"name": "Ridge Approach", "style": "open", "points": [Vector2(722, -1860), Vector2(655, -1765), Vector2(604, -1664), Vector2(477, -1567), Vector2(248, -1519), Vector2(0, -1519), Vector2(-233, -1539), Vector2(-438, -1590), Vector2(-580, -1671), Vector2(-693, -1759), Vector2(-798, -1860), Vector2(-791, -1975), Vector2(-626, -2063), Vector2(-417, -2117), Vector2(-222, -2166), Vector2(0, -2199), Vector2(237, -2186), Vector2(456, -2140), Vector2(650, -2071), Vector2(752, -1969)]},
		{"name": "Boss Arena", "style": "arena", "points": [Vector2(420, -2800), Vector2(406, -2691), Vector2(364, -2590), Vector2(297, -2503), Vector2(210, -2436), Vector2(109, -2394), Vector2(0, -2380), Vector2(-109, -2394), Vector2(-210, -2436), Vector2(-297, -2503), Vector2(-364, -2590), Vector2(-406, -2691), Vector2(-420, -2800), Vector2(-406, -2909), Vector2(-364, -3010), Vector2(-297, -3097), Vector2(-210, -3164), Vector2(-109, -3206), Vector2(0, -3220), Vector2(109, -3206), Vector2(210, -3164), Vector2(297, -3097), Vector2(364, -3010), Vector2(406, -2909)]},
	],
	"barriers": [
		# Crash Site: two lakes, the wreck of the ship, a few rocks, a thicket
		{"kind": "gap", "points": [Vector2(-215, 3330), Vector2(-200, 3395), Vector2(-271, 3438), Vector2(-360, 3451), Vector2(-437, 3424), Vector2(-507, 3390), Vector2(-555, 3330), Vector2(-494, 3275), Vector2(-441, 3230), Vector2(-360, 3211), Vector2(-267, 3216), Vector2(-213, 3270)]},
		{"kind": "gap", "points": [Vector2(453, 3470), Vector2(440, 3521), Vector2(387, 3554), Vector2(320, 3559), Vector2(260, 3546), Vector2(190, 3525), Vector2(193, 3470), Vector2(215, 3426), Vector2(257, 3390), Vector2(320, 3369), Vector2(390, 3381), Vector2(415, 3430)]},
		{"kind": "solid", "points": [Vector2(-150, 3020), Vector2(60, 2980), Vector2(120, 3040), Vector2(-90, 3090)]},
		{"kind": "solid", "points": [Vector2(150, 3120), Vector2(260, 3080), Vector2(300, 3160), Vector2(190, 3190)]},
		{"kind": "solid", "points": [Vector2(-480, 3050), Vector2(-495, 3081), Vector2(-529, 3089), Vector2(-556, 3067), Vector2(-556, 3033), Vector2(-529, 3011), Vector2(-495, 3019)]},
		{"kind": "solid", "points": [Vector2(565, 3250), Vector2(548, 3285), Vector2(510, 3294), Vector2(479, 3270), Vector2(479, 3230), Vector2(510, 3206), Vector2(548, 3215)]},
		{"kind": "cover", "points": [Vector2(678, 3000), Vector2(653, 3049), Vector2(591, 3069), Vector2(526, 3076), Vector2(462, 3052), Vector2(458, 3000), Vector2(475, 2955), Vector2(523, 2917), Vector2(594, 2924), Vector2(640, 2958)]},
		{"kind": "cover", "points": [Vector2(-456, 3480), Vector2(-478, 3528), Vector2(-533, 3546), Vector2(-595, 3567), Vector2(-638, 3525), Vector2(-656, 3480), Vector2(-640, 3434), Vector2(-595, 3394), Vector2(-534, 3415), Vector2(-476, 3431)]},
		# Canyon Pass: boulders to duck behind
		{"kind": "solid", "points": [Vector2(-574, 2390), Vector2(-588, 2418), Vector2(-618, 2425), Vector2(-642, 2406), Vector2(-642, 2374), Vector2(-618, 2355), Vector2(-588, 2362)]},
		{"kind": "solid", "points": [Vector2(-484, 1880), Vector2(-498, 1908), Vector2(-528, 1915), Vector2(-552, 1896), Vector2(-552, 1864), Vector2(-528, 1845), Vector2(-498, 1852)]},
		{"kind": "solid", "points": [Vector2(-610, 2160), Vector2(-621, 2183), Vector2(-647, 2189), Vector2(-667, 2173), Vector2(-667, 2147), Vector2(-647, 2131), Vector2(-621, 2137)]},
		# Flooded Ruins: a channel with a bridge gap, broken walls, overgrowth
		{"kind": "gap", "points": [Vector2(240, 2170), Vector2(560, 2170), Vector2(560, 2250), Vector2(240, 2250)]},
		{"kind": "gap", "points": [Vector2(700, 2170), Vector2(1100, 2170), Vector2(1100, 2250), Vector2(700, 2250)]},
		{"kind": "solid", "points": [Vector2(380, 2400), Vector2(440, 2400), Vector2(440, 2520), Vector2(380, 2520)]},
		{"kind": "solid", "points": [Vector2(820, 2480), Vector2(960, 2480), Vector2(960, 2530), Vector2(820, 2530)]},
		{"kind": "solid", "points": [Vector2(900, 1880), Vector2(960, 1880), Vector2(960, 2010), Vector2(900, 2010)]},
		{"kind": "cover", "points": [Vector2(578, 1980), Vector2(540, 2015), Vector2(503, 2051), Vector2(438, 2050), Vector2(392, 2020), Vector2(378, 1980), Vector2(378, 1933), Vector2(441, 1917), Vector2(499, 1917), Vector2(554, 1937)]},
		{"kind": "cover", "points": [Vector2(1067, 2370), Vector2(1046, 2418), Vector2(1011, 2466), Vector2(953, 2454), Vector2(912, 2419), Vector2(887, 2370), Vector2(901, 2312), Vector2(955, 2294), Vector2(1008, 2283), Vector2(1058, 2313)]},
		# Station Lobby and Lab Hall: pillars and benches; Armory: crates
		{"kind": "solid", "points": [Vector2(-330, 1290), Vector2(-270, 1290), Vector2(-270, 1350), Vector2(-330, 1350)]},
		{"kind": "solid", "points": [Vector2(270, 1290), Vector2(330, 1290), Vector2(330, 1350), Vector2(270, 1350)]},
		{"kind": "solid", "points": [Vector2(-330, 1440), Vector2(-270, 1440), Vector2(-270, 1500), Vector2(-330, 1500)]},
		{"kind": "solid", "points": [Vector2(270, 1440), Vector2(330, 1440), Vector2(330, 1500), Vector2(270, 1500)]},
		{"kind": "solid", "points": [Vector2(-480, 560), Vector2(-300, 560), Vector2(-300, 600), Vector2(-480, 600)]},
		{"kind": "solid", "points": [Vector2(300, 560), Vector2(480, 560), Vector2(480, 600), Vector2(300, 600)]},
		{"kind": "solid", "points": [Vector2(-140, 660), Vector2(140, 660), Vector2(140, 700), Vector2(-140, 700)]},
		{"kind": "solid", "points": [Vector2(980, 1220), Vector2(1060, 1220), Vector2(1060, 1300), Vector2(980, 1300)]},
		{"kind": "solid", "points": [Vector2(1220, 1450), Vector2(1300, 1450), Vector2(1300, 1530), Vector2(1220, 1530)]},
		{"kind": "solid", "points": [Vector2(1150, 1250), Vector2(1210, 1250), Vector2(1210, 1310), Vector2(1150, 1310)]},
		# Overgrown Courtyard: trunks, undergrowth, a pond
		{"kind": "solid", "points": [Vector2(-564, -100), Vector2(-575, -75), Vector2(-600, -64), Vector2(-625, -75), Vector2(-636, -100), Vector2(-625, -125), Vector2(-600, -136), Vector2(-575, -125)]},
		{"kind": "solid", "points": [Vector2(-168, -300), Vector2(-177, -277), Vector2(-200, -268), Vector2(-223, -277), Vector2(-232, -300), Vector2(-223, -323), Vector2(-200, -332), Vector2(-177, -323)]},
		{"kind": "solid", "points": [Vector2(286, 40), Vector2(275, 65), Vector2(250, 76), Vector2(225, 65), Vector2(214, 40), Vector2(225, 15), Vector2(250, 4), Vector2(275, 15)]},
		{"kind": "solid", "points": [Vector2(684, -250), Vector2(674, -226), Vector2(650, -216), Vector2(626, -226), Vector2(616, -250), Vector2(626, -274), Vector2(650, -284), Vector2(674, -274)]},
		{"kind": "solid", "points": [Vector2(-320, 120), Vector2(-329, 141), Vector2(-350, 150), Vector2(-371, 141), Vector2(-380, 120), Vector2(-371, 99), Vector2(-350, 90), Vector2(-329, 99)]},
		{"kind": "cover", "points": [Vector2(-599, 80), Vector2(-594, 138), Vector2(-662, 167), Vector2(-736, 164), Vector2(-788, 128), Vector2(-839, 80), Vector2(-788, 32), Vector2(-736, -4), Vector2(-662, -7), Vector2(-594, 22)]},
		{"kind": "cover", "points": [Vector2(207, -260), Vector2(195, -203), Vector2(135, -173), Vector2(70, -185), Vector2(3, -202), Vector2(-13, -260), Vector2(17, -309), Vector2(67, -344), Vector2(138, -356), Vector2(181, -308)]},
		{"kind": "cover", "points": [Vector2(719, 60), Vector2(692, 109), Vector2(632, 132), Vector2(568, 132), Vector2(499, 114), Vector2(499, 60), Vector2(514, 15), Vector2(564, -20), Vector2(636, -21), Vector2(677, 19)]},
		{"kind": "gap", "points": [Vector2(15, 60), Vector2(1, 97), Vector2(-51, 114), Vector2(-100, 128), Vector2(-163, 129), Vector2(-191, 93), Vector2(-205, 60), Vector2(-190, 27), Vector2(-161, -8), Vector2(-100, -12), Vector2(-53, 8), Vector2(-1, 23)]},
		# Greenhouse Dome: thick planting; Seed Vault: crates
		{"kind": "cover", "points": [Vector2(-760, -900), Vector2(-806, -842), Vector2(-860, -795), Vector2(-944, -786), Vector2(-1001, -838), Vector2(-1020, -900), Vector2(-1016, -971), Vector2(-940, -1004), Vector2(-863, -995), Vector2(-790, -967)]},
		{"kind": "cover", "points": [Vector2(-477, -1200), Vector2(-522, -1144), Vector2(-571, -1082), Vector2(-663, -1097), Vector2(-728, -1139), Vector2(-757, -1200), Vector2(-748, -1273), Vector2(-658, -1291), Vector2(-576, -1306), Vector2(-501, -1268)]},
		{"kind": "cover", "points": [Vector2(-743, -1250), Vector2(-743, -1200), Vector2(-791, -1171), Vector2(-848, -1175), Vector2(-885, -1208), Vector2(-923, -1250), Vector2(-889, -1294), Vector2(-847, -1323), Vector2(-792, -1327), Vector2(-739, -1302)]},
		{"kind": "solid", "points": [Vector2(-730, -1050), Vector2(-739, -1029), Vector2(-760, -1020), Vector2(-781, -1029), Vector2(-790, -1050), Vector2(-781, -1071), Vector2(-760, -1080), Vector2(-739, -1071)]},
		{"kind": "solid", "points": [Vector2(-534, -900), Vector2(-542, -882), Vector2(-560, -874), Vector2(-578, -882), Vector2(-586, -900), Vector2(-578, -918), Vector2(-560, -926), Vector2(-542, -918)]},
		{"kind": "solid", "points": [Vector2(-1600, -1200), Vector2(-1520, -1200), Vector2(-1520, -1120), Vector2(-1600, -1120)]},
		{"kind": "solid", "points": [Vector2(-1400, -950), Vector2(-1330, -950), Vector2(-1330, -880), Vector2(-1400, -880)]},
		# Ridge Approach: rocks, scrub
		{"kind": "solid", "points": [Vector2(-410, -1750), Vector2(-425, -1719), Vector2(-459, -1711), Vector2(-486, -1733), Vector2(-486, -1767), Vector2(-459, -1789), Vector2(-425, -1781)]},
		{"kind": "solid", "points": [Vector2(520, -1950), Vector2(505, -1919), Vector2(471, -1911), Vector2(444, -1933), Vector2(444, -1967), Vector2(471, -1989), Vector2(505, -1981)]},
		{"kind": "cover", "points": [Vector2(-49, -1700), Vector2(-53, -1655), Vector2(-116, -1632), Vector2(-181, -1640), Vector2(-242, -1658), Vector2(-269, -1700), Vector2(-231, -1737), Vector2(-184, -1766), Vector2(-113, -1773), Vector2(-64, -1740)]},
		# Boss Arena: four pillars
		{"kind": "solid", "points": [Vector2(248, -2800), Vector2(240, -2780), Vector2(220, -2772), Vector2(200, -2780), Vector2(192, -2800), Vector2(200, -2820), Vector2(220, -2828), Vector2(240, -2820)]},
		{"kind": "solid", "points": [Vector2(-192, -2800), Vector2(-200, -2780), Vector2(-220, -2772), Vector2(-240, -2780), Vector2(-248, -2800), Vector2(-240, -2820), Vector2(-220, -2828), Vector2(-200, -2820)]},
		{"kind": "solid", "points": [Vector2(28, -2580), Vector2(20, -2560), Vector2(0, -2552), Vector2(-20, -2560), Vector2(-28, -2580), Vector2(-20, -2600), Vector2(0, -2608), Vector2(20, -2600)]},
		{"kind": "solid", "points": [Vector2(28, -3020), Vector2(20, -3000), Vector2(0, -2992), Vector2(-20, -3000), Vector2(-28, -3020), Vector2(-20, -3040), Vector2(0, -3048), Vector2(20, -3040)]},
	],
	"beacons": [
		{"name": "Station Beacon", "at": Vector2(0, 1400)},
		{"name": "Ridge Beacon", "at": Vector2(260, -1960)},
	],
	"groups": [
		{"area": "Crash Site", "at": Vector2(300, 2930), "enemies": {"grunt": 2}, "per_extra_player": {"grunt": 0.5}},
		{"area": "Crash Site", "at": Vector2(-300, 2930), "enemies": {"grunt": 2}, "per_extra_player": {"grunt": 0.5}},
		{"area": "Canyon Pass", "at": Vector2(-640, 2330), "enemies": {"grunt": 3}, "per_extra_player": {"grunt": 0.5}},
		{"area": "Canyon Pass", "at": Vector2(-560, 1820), "enemies": {"grunt": 2, "armored": 1}, "per_extra_player": {"grunt": 0.5}},
		{"area": "Flooded Ruins", "at": Vector2(520, 2430), "enemies": {"grunt": 3}, "per_extra_player": {"grunt": 0.5}},
		{"area": "Flooded Ruins", "at": Vector2(830, 1960), "enemies": {"grunt": 2, "armored": 1}, "per_extra_player": {"grunt": 0.5}},
		{"area": "Station Lobby", "at": Vector2(-380, 1220), "enemies": {"grunt": 3}, "per_extra_player": {"grunt": 0.5}},
		{"area": "Armory", "at": Vector2(1120, 1380), "enemies": {"grunt": 2, "armored": 2}, "per_extra_player": {"grunt": 0.5, "armored": 0.25}},
		{"area": "Lab Hall", "at": Vector2(-350, 520), "enemies": {"grunt": 3}, "per_extra_player": {"grunt": 0.5}},
		{"area": "Lab Hall", "at": Vector2(350, 520), "enemies": {"grunt": 2, "armored": 1}, "per_extra_player": {"grunt": 0.5}},
		{"area": "Overgrown Courtyard", "at": Vector2(-420, -200), "enemies": {"grunt": 3, "armored": 1}, "per_extra_player": {"grunt": 0.5}},
		{"area": "Overgrown Courtyard", "at": Vector2(450, -150), "enemies": {"grunt": 3}, "per_extra_player": {"grunt": 0.5}},
		{"area": "Greenhouse Dome", "at": Vector2(-760, -1100), "enemies": {"grunt": 3, "armored": 1}, "per_extra_player": {"grunt": 0.5, "armored": 0.25}},
		{"area": "Seed Vault", "at": Vector2(-1460, -1050), "enemies": {"grunt": 2, "armored": 2}, "per_extra_player": {"grunt": 0.5, "armored": 0.25}},
		{"area": "Root Tunnels", "at": Vector2(800, -720), "enemies": {"grunt": 2}, "per_extra_player": {"grunt": 0.5}},
		{"area": "Root Tunnels", "at": Vector2(780, -1380), "enemies": {"grunt": 2, "armored": 1}, "per_extra_player": {"grunt": 0.5}},
		{"area": "Ridge Approach", "at": Vector2(-380, -1880), "enemies": {"grunt": 3, "armored": 1}, "per_extra_player": {"grunt": 0.5, "armored": 0.25}},
		{"area": "Boss Arena", "at": Vector2(0, -2800), "enemies": {"warden": 1}},
	],
}
