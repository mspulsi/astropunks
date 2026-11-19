extends Screen
## S18. The end of a Level: outcome and a summary of the run.
## (Recording it as a Level Result comes with ticket 04.)
##
## args: outcome ("won" | "failed"), time (s), waves, waves_cleared, kills,
## party_size, role.


func build() -> void:
	var won: bool = args.get("outcome", "") == "won"
	var root := page("Level cleared!" if won else "Level failed", false)
	var sub := label("Nice work, the Party held." if won else "Everyone went down. Regroup and try again.", true, 18)
	root.add_child(sub)
	var secs := int(args.get("time", 0.0))
	var rows := [
		["Outcome", "Won" if won else "Failed"],
		["Time", "%d:%02d" % [secs / 60, secs % 60]],
		["Waves cleared", "%d / %d" % [args.get("waves_cleared", 0), args.get("waves", 0)]],
		["Grunts defeated", str(args.get("kills", 0))],
		["Party size", str(args.get("party_size", 1))],
	]
	for r in rows:
		var row := card_row(root)
		var k := label(r[0], true)
		k.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(k)
		row.add_child(label(r[1], false, 18, false))
	root.add_child(spacer())
	var again := button("Play again")
	again.pressed.connect(func():
		navigate.emit("level", {"role": args.get("role", "damager"), "_replace_top": true}))
	root.add_child(again)
	var home := button("Back to Home", "Primary")
	home.pressed.connect(func(): navigate.emit("home", {"_root": true}))
	root.add_child(home)
