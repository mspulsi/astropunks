extends Screen
## S8. Explains why Bluetooth and Local Network are needed before the iOS popup (S9).
## The real permission request comes later via the Swift plugin; for now Continue just moves on.


func build() -> void:
	var root := page("Before we start")
	root.add_child(spacer())
	var h := label("Find your friends", false, 24)
	h.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root.add_child(h)
	var body := label("Bluetooth and local network let your phones find each other. They are only used for people in the same room.", true)
	body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root.add_child(body)
	root.add_child(spacer())
	var go := button("Continue", "Primary")
	go.pressed.connect(func(): navigate.emit(args.get("next", "home"), {"_replace_top": true}))
	root.add_child(go)
	var later := button("Not now")
	later.pressed.connect(func(): back.emit())
	root.add_child(later)
