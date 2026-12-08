extends Screen
## S6. Level history (ticket 04): the player's finished Levels, newest first.
## Results not uploaded yet show "queued" (ADR 0005); each can be deleted.
## Debug builds add a button that records a made-up result, to show the queue
## and sync without playing a whole Level.

var _list: VBoxContainer
var _note: Label


func build() -> void:
	var root := page("Level history")
	_note = caption("")
	_note.visible = false
	root.add_child(_note)
	if OS.is_debug_build():
		var fake := button("+ Test result", "Ghost")
		fake.pressed.connect(_record_fake)
		root.add_child(fake)
	_list = scroll_list(root)
	Store.changed.connect(_rebuild)
	_rebuild()
	Store.sync_results()


func _exit_tree() -> void:
	Store.changed.disconnect(_rebuild)


func _rebuild() -> void:
	clear(_list)
	if Store.results.is_empty():
		_list.add_child(label("No finished Levels yet. Your results show up here.", true))
	for r in Store.results:
		var row := card_row(_list)
		var info := VBoxContainer.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info.add_child(label(r["title"]))
		info.add_child(label(r["detail"] + ("" if r["synced"] else "  ·  queued"), true, 14))
		row.add_child(info)
		var id: String = r["id"]
		var del := button("Delete", "Ghost")
		del.pressed.connect(func(): _delete(id, del))
		row.add_child(del)


func _delete(id: String, del: Button) -> void:
	del.disabled = true
	var err := await Store.delete_result(id)
	if not is_inside_tree():
		return
	_note.text = err
	_note.visible = err != ""
	if is_instance_valid(del):
		del.disabled = false


## A made-up finished Level (debug builds only): random Party size, outcome and length.
func _record_fake() -> void:
	var outcome := "won" if randf() < 0.5 else "failed"
	Store.record_result("reach", Store.active_role_key(), randi_range(1, 6), outcome, randf_range(240.0, 1500.0))
