extends Screen
## S18. The end of a Level: outcome and a summary of the run.
## (Recording it as a Level Result comes with ticket 04.)
##
## args: outcome ("won" | "failed"), time (s), waves, waves_cleared, kills,
## areas, areas_cleared (explored map Levels, instead of waves), level,
## party_size, role, reason ("host_lost" when the Host left), networked,
## net ({ping, lost, stalls, is_host}: network quality, for playtests).


func build() -> void:
	var won: bool = args.get("outcome", "") == "won"
	var root := page("Level cleared!" if won else "Level failed", false)
	var why := "Everyone went down. Regroup and try again."
	if args.get("reason") == "host_lost":
		why = "The Host left, so the Level ended."
	var sub := label("Nice work, the Party held." if won else why, true, 18)
	root.add_child(sub)
	var secs := int(args.get("time", 0.0))
	var rows := [
		["Outcome", "Won" if won else "Failed"],
		["Time", "%d:%02d" % [secs / 60, secs % 60]],
		["Areas cleared", "%d / %d" % [args.get("areas_cleared", 0), args.get("areas", 0)]] if args.get("areas", 0) > 0
			else ["Waves cleared", "%d / %d" % [args.get("waves_cleared", 0), args.get("waves", 0)]],
		["Enemies defeated", str(args.get("kills", 0))],
		["Party size", str(args.get("party_size", 1))],
	]
	if args.get("beacon", "") != "":
		rows.insert(3, ["Last Beacon", args["beacon"]])
	var net: Dictionary = args.get("net", {})
	if not net.is_empty():
		rows.append(["Average ping", "%d ms" % net["ping"]])
		if not net["is_host"]:
			rows.append(["Snapshots lost", "%.1f%%" % net["lost"]])
			rows.append(["Playback stalls", "%d ticks" % net["stalls"]])
	for r in rows:
		var row := card_row(root)
		var k := label(r[0], true)
		k.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(k)
		row.add_child(label(r[1], false, 18, false))
	root.add_child(spacer())
	var again := button("Play again")
	again.pressed.connect(func():
		if args.get("via") == "lobby":
			# Back to a Lobby: the Host opens a new game, others join again.
			navigate.emit("lobby_host" if args.get("was_host", false) else "join", {"_replace_top": true})
		elif args.get("networked", false):
			navigate.emit("lan_test", {"_replace_top": true})
		else:
			navigate.emit("level", {"role": args.get("role", "damager"), "level": args.get("level", "practice"), "_replace_top": true}))
	root.add_child(again)
	var home := button("Back to Home", "Primary")
	home.pressed.connect(func(): navigate.emit("home", {"_root": true}))
	root.add_child(home)
