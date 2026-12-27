class_name MemberList
extends VBoxContainer

## A list of people. Keeps the row of everyone who stays, so a click or an animation isn't lost when
## someone else comes or goes.

## Someone was clicked.
signal chosen(member_id: StringName)

const ROW := preload("res://scenes/ui/member_row.tscn")

var _rows: Dictionary[StringName, MemberRow] = {}


## Shows a row for each of [param members], in that order.
func update(members: Array[Member]) -> void:
	var ids := members.map(func(m: Member) -> StringName: return m.id)
	for id: StringName in _rows.keys():
		if not ids.has(id):
			_rows[id].queue_free()
			remove_child(_rows[id])
			_rows.erase(id)

	for i in ids.size():
		if not _rows.has(ids[i]):
			_add_row(ids[i])
		move_child(_rows[ids[i]], i)


## Null if they aren't in this list.
func row(member_id: StringName) -> MemberRow:
	return _rows.get(member_id)


## In the order shown.
func rows() -> Array[MemberRow]:
	var out: Array[MemberRow] = []
	out.assign(get_children())
	return out


func _add_row(id: StringName) -> void:
	var added: MemberRow = ROW.instantiate()
	added.pressed.connect(chosen.emit.bind(id))
	add_child(added)
	_rows[id] = added
	UiTween.fade_in(added)
