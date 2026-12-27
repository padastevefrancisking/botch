class_name MemberList
extends VBoxContainer

## A list of people. Keeps the row of everyone who stays, so a click or an animation isn't lost when
## someone else comes or goes. The Storyteller can also drag players to another seat (LOB-04).

## Someone was clicked.
signal chosen(member_id: StringName)
## [param position] is their new place in the list, counted without them.
signal move_wanted(member_id: StringName, position: int)

const ROW := preload("res://scenes/ui/member_row.tscn")
const LINE_COLOR := Color("ffbc75")
const LINE_WIDTH := 2.0

var can_reorder := false

var _rows: Dictionary[StringName, MemberRow] = {}
## Shows where a dragged row will land.
var _line := ColorRect.new()
var _dropped: StringName


func _ready() -> void:
	_line.color = LINE_COLOR
	_line.mouse_filter = MOUSE_FILTER_IGNORE
	_line.top_level = true
	_line.hide()
	add_child(_line, false, INTERNAL_MODE_BACK)


func _notification(what: int) -> void:
	if what == NOTIFICATION_DRAG_END:
		_line.hide()


func _input(event: InputEvent) -> void:
	if _line.visible and event is InputEventMouseMotion:
		if not get_global_rect().has_point(event.position):
			_line.hide()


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
		_rows[ids[i]].show_moves(can_reorder, i > 0, i < ids.size() - 1)

	if _rows.has(_dropped):
		UiTween.appear(_rows[_dropped])
	_dropped = &""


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
	added.up_button.pressed.connect(_move_by.bind(id, -1))
	added.down_button.pressed.connect(_move_by.bind(id, 1))
	add_child(added)
	# The small buttons lie on the row, so they have to accept a drop too
	for control: Control in [added, added.up_button, added.down_button]:
		var drag := _start_drag.bind(id) if control == added else Callable()
		control.set_drag_forwarding(drag, _can_drop.bind(id), _drop.bind(id))
	_rows[id] = added
	UiTween.fade_in(added)


func _move_by(id: StringName, by: int) -> void:
	move_wanted.emit(id, _rows[id].get_index() + by)


## What is dragged is only their id, because others may come and go meanwhile.
func _start_drag(_at: Vector2, id: StringName) -> Variant:
	if not can_reorder:
		return null

	var preview := PanelContainer.new()
	var label := Label.new()
	label.text = _rows[id].name_label.text
	preview.add_child(label)
	_rows[id].set_drag_preview(preview)
	return id


func _can_drop(at: Vector2, data: Variant, over: StringName) -> bool:
	var position := _new_position(at, data, over)
	_line.visible = position >= 0
	if _line.visible:
		var target := _rows[over]
		var y := target.size.y if at.y >= target.size.y / 2 else 0.0
		_line.size = Vector2(target.size.x, LINE_WIDTH)
		_line.global_position = target.global_position + Vector2(0, y - LINE_WIDTH / 2)
	return _line.visible


func _drop(at: Vector2, data: Variant, over: StringName) -> void:
	_dropped = data
	move_wanted.emit(data, _new_position(at, data, over))


## Where whoever is dragged lands when dropped on the row of [param over], or -1 if that changes
## nothing. The upper half means above that row, and the lower half below it.
func _new_position(at: Vector2, data: Variant, over: StringName) -> int:
	if not can_reorder or not data is StringName or not _rows.has(data):
		return -1

	var target := _rows[over]
	var position := target.get_index()
	if at.y >= target.size.y / 2:
		position += 1
	# Everyone below moves up once they are taken out
	var from := _rows[data].get_index()
	if position > from:
		position -= 1
	return position if position != from else -1
