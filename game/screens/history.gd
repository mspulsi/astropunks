extends Screen
## S6. Level Result history. Unsynced rows show "queued" (ADR 0005).

var _list: VBoxContainer


func build() -> void:
	var root := page("Level history")
	_list = scroll_list(root)
	Store.changed.connect(_rebuild)
	_rebuild()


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
		var id: int = r["id"]
		var del := Button.new()
		del.text = "Delete"
		del.pressed.connect(func(): Store.delete_result(id))
		row.add_child(del)
