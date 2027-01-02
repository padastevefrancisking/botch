class_name QuestionPanel
extends PanelContainer

## One question to the Storyteller (ST-11, ST-12), with the usual answer already picked. Roles and
## numbers are chosen from lists, and players by clicking them in the [PlayerCircle].

## [param answer] is null if they agree.
signal answered(number: int, answer: Variant)
signal sent_back(number: int)

const YES_NO := ["Yes", "No"]

## What the player did, if they did something, and the votes if it happened during a vote.
@export var action_label: Label
@export var question_label: Label
## What the player will read.
@export var preview: Label
## Whether that is true, or what is wrong with it.
@export var hint: Label
## As many as there are Demon bluffs.
@export var lists: Array[OptionButton]
@export var confirm_button: Button
@export var back_button: Button

var _view: GameView
var _table: PlayerTable
var _question := {}
## What each entry of a list stands for, by list.
var _values: Array[Array] = [[], [], []]
## The wrong roles for the Spy, by player.
var _lies := {}


func setup(table: PlayerTable) -> void:
	_table = table
	table.selection_changed.connect(_on_player_chosen)
	confirm_button.pressed.connect(_on_confirm)
	back_button.pressed.connect(func() -> void: sent_back.emit(_question["number"]))
	for i in lists.size():
		lists[i].item_selected.connect(_on_listed.bind(i).unbind(1))


## Shows the open question. What was picked so far stays, unless it's another question.
func update(view: GameView) -> void:
	_view = view
	var question := view.question()
	if question.is_empty():
		if visible:
			close()
		return
	var done: Dictionary = question["action"]
	# Hands still go up and down while the question is open
	var lines := [Wording.action(done, view), DayWording.vote_count(view)]
	action_label.text = "\n".join(lines.filter(func(line: String) -> bool: return line != ""))
	action_label.visible = action_label.text != ""
	if visible and question["number"] == _question["number"]:
		return

	show()
	_question = question
	_lies = {}
	question_label.text = Wording.question(question, view)
	back_button.visible = done["kind"] != GameAction.START
	back_button.text = "Send back" if done["player"] != &"" else "Not now"
	for i in lists.size():
		_fill(i, [], [])
	_table.stop_choosing()
	_offer()
	_refresh()


func close() -> void:
	hide()
	_question = {}
	_table.stop_choosing()


## An [InfoKinds] id, or empty if they learn nothing.
func _kind() -> StringName:
	return _question.get("kind", &"")


## Fills the lists and the circle with what may be answered, starting on the usual answer.
func _offer() -> void:
	if _question.has("reason"):
		_offer_choice()
	if not _question.has("info"):
		return

	var info: Dictionary = _question["info"]
	var options: Dictionary = _question["options"]
	match _kind():
		InfoKinds.EVIL:
			for i in lists.size():
				_fill(i, options["bluffs"], options["bluffs"].map(Wording.role_name))
				_select(i, info["bluffs"][i])
		InfoKinds.ONE_OF:
			_offer_one_of(info, options)
	if not _question["may_be_false"]:
		return

	match _kind():
		InfoKinds.COUNT, InfoKinds.PAIR:
			var numbers := range(options["highest"] + 1)
			_fill(0, numbers, numbers.map(str))
			_select(0, info["count"])
		InfoKinds.YES_NO:
			_fill(0, [true, false], YES_NO)
			_select(0, info["yes"])
		InfoKinds.IDENTITY:
			var reveals: Array = options["reveals"][info["subject"]]
			_fill(0, reveals, reveals.map(Wording.role_name))
		InfoKinds.GRIMOIRE:
			var others: Array = info["entries"].map(
				func(e: Dictionary) -> StringName: return e["player"]
			)
			others.erase(info["receiver"])
			_fill(0, options["roles"], options["roles"].map(Wording.role_name))
			_table.choose(1, others)


func _offer_choice() -> void:
	var options: Array = _question["options"]
	if not _view.player(options[0]).is_empty():
		_table.choose(1, options, [_question["default"]])
		return
	_fill(0, options, options.map(Wording.role_name))
	_select(0, _question["default"])


func _offer_one_of(info: Dictionary, options: Dictionary) -> void:
	var reveals: Array = options["reveals"].duplicate()
	var names := reveals.map(Wording.role_name)
	if options["can_say_none"]:
		reveals.append(&"")
		names.append(Wording.NONE_IN_PLAY)
	_fill(0, reveals, names)
	# "None in play" is already a different kind of info
	var is_none: bool = info["kind"] != InfoKinds.ONE_OF
	_select(0, &"" if is_none else info["reveal_id"])
	if not is_none:
		_table.choose(options["shown"], options["players"], info["among"])


## An empty list is hidden, and so is one without a choice.
func _fill(index: int, values: Array, names: Array) -> void:
	_values[index] = values
	lists[index].clear()
	for text: String in names:
		lists[index].add_item(text)
		var item := lists[index].item_count - 1
		lists[index].get_popup().set_item_as_radio_checkable(item, false)
	lists[index].visible = values.size() > 1


func _select(index: int, value: Variant) -> void:
	lists[index].select(_values[index].find(value))


## What is picked in a list, or null if there is nothing to pick.
func _picked(index: int) -> Variant:
	var values := _values[index]
	return values[lists[index].selected] if not values.is_empty() else null


func _on_listed(_index: int) -> void:
	if _kind() == InfoKinds.ONE_OF:
		_suggest_players()
	elif _kind() == InfoKinds.GRIMOIRE and not _table.selection.is_empty():
		_lies[_table.selection[0]] = _picked(0)
	_refresh()


func _on_player_chosen() -> void:
	if _question.is_empty():
		return
	if _kind() == InfoKinds.GRIMOIRE and not _table.selection.is_empty():
		_select(0, _role_shown(_table.selection[0]))
	_refresh()


## After another role is picked, points at someone who looks like it, and at someone who doesn't.
func _suggest_players() -> void:
	var options: Dictionary = _question["options"]
	var role: StringName = _picked(0)
	if role == &"":
		_table.stop_choosing()
		return

	var seen: Dictionary = options["seen"]
	var real: Array = options["players"].filter(
		func(id: StringName) -> bool: return seen[id] == role
	)
	var others: Array = options["players"].filter(
		func(id: StringName) -> bool: return seen[id] != role
	)
	var players := (real.slice(0, 1) + others).slice(0, options["shown"])
	_table.choose(options["shown"], options["players"], players)


## The role the Spy will see on the page of [param player].
func _role_shown(player: StringName) -> StringName:
	if _lies.has(player):
		return _lies[player]
	for page: Dictionary in _question["info"]["entries"]:
		if page["player"] == player:
			return page["role_id"]
	return &""


func _refresh() -> void:
	var problem := _problem()
	confirm_button.disabled = problem != ""
	confirm_button.text = _confirm_text()
	preview.visible = _question.has("info") and problem == ""
	preview.text = _preview() if preview.visible else ""
	hint.text = problem
	if problem == "" and _question.get("may_be_false", false):
		hint.text = "This is true." if _is_true() else "This isn't true."
	elif problem == "":
		hint.text = _how_to_change()
	hint.visible = hint.text != ""


func _confirm_text() -> String:
	if _question.has("info"):
		return "Tell %s" % Wording.player_name(_question["info"]["receiver"], _view)
	return "Allow it" if _question.has("winner") else "Choose"


func _how_to_change() -> String:
	if _question.has("reason") and not _view.player(_question["options"][0]).is_empty():
		return "Click another player to change it."
	return ""


## Why this can't be the answer, or empty if it can.
func _problem() -> String:
	if _question.has("reason") and _answer() == null:
		return "Click a player."
	match _kind():
		InfoKinds.EVIL:
			var bluffs: Array = _answer()
			if bluffs.any(func(id: StringName) -> bool: return bluffs.count(id) > 1):
				return "Choose %d different roles." % bluffs.size()
		InfoKinds.ONE_OF:
			var shown: int = _question["options"]["shown"]
			if _picked(0) != &"" and _table.selection.size() != shown:
				return "Click %d players." % shown
			if not _question["may_be_false"] and not _is_true():
				return "Exactly one of them has to be the %s." % Wording.role_name(_picked(0))
	return ""


## Whether what they will read is the truth.
func _is_true() -> bool:
	var info: Dictionary = _question["info"]
	match _kind():
		InfoKinds.COUNT, InfoKinds.PAIR:
			return _picked(0) == info["count"]
		InfoKinds.YES_NO:
			return _picked(0) == info["yes"]
		InfoKinds.IDENTITY:
			return _picked(0) == info["reveal_id"]
		InfoKinds.GRIMOIRE:
			return info["entries"].all(
				func(e: Dictionary) -> bool:
					return _lies.get(e["player"], e["role_id"]) == e["role_id"]
			)
		InfoKinds.ONE_OF:
			return _is_one_of_true(_question["options"])
	return true


func _is_one_of_true(options: Dictionary) -> bool:
	var seen: Dictionary = options["seen"]
	if _picked(0) != &"":
		var real := _table.selection.filter(
			func(id: StringName) -> bool: return seen[id] == _picked(0)
		)
		return real.size() == 1

	# Nobody who looks like that team
	return seen.values().all(
		func(role: StringName) -> bool:
			return Teams.get_id(RoleDef.load_by_id(role).team) != options["none_of"]
	)


## What the player will read, with the answer picked so far.
func _preview() -> String:
	var info: Dictionary = _question["info"].duplicate(true)
	match _kind():
		InfoKinds.EVIL:
			info["bluffs"] = _answer()
		InfoKinds.ONE_OF:
			_preview_one_of(info)
		InfoKinds.GRIMOIRE:
			return _preview_grimoire()
		_ when _question["may_be_false"]:
			var key: String = {InfoKinds.YES_NO: "yes", InfoKinds.IDENTITY: "reveal_id"}.get(
				_kind(), "count"
			)
			info[key] = _picked(0)
	return Wording.info(info, _view)


func _preview_one_of(info: Dictionary) -> void:
	if _picked(0) == &"":
		info["kind"] = InfoKinds.COUNT
		info["count"] = 0
		info["among"] = []
		info["reveal_id"] = _question["options"]["none_of"]
		return

	# In seat order, as the host does, so the order gives nothing away
	info["kind"] = InfoKinds.ONE_OF
	info["reveal_id"] = _picked(0)
	info["among"] = _question["options"]["players"].filter(
		func(id: StringName) -> bool: return _table.selection.has(id)
	)


## Too long to show in full.
func _preview_grimoire() -> String:
	var text := "Everyone's role and what affects them."
	for player: StringName in _lies:
		var who := Wording.player_name(player, _view)
		text += " %s as the %s." % [who, Wording.role_name(_lies[player])]
	return text


## In the shape that the host expects, see [method InfoForm.take]. Null agrees with the usual one.
func _answer() -> Variant:
	var answer: Variant = _picked(0)
	if _question.has("reason") and _values[0].is_empty():
		answer = _table.selection[0] if not _table.selection.is_empty() else null

	match _kind():
		InfoKinds.EVIL:
			answer = range(lists.size()).map(_picked)
		InfoKinds.ONE_OF:
			answer = {"reveal": answer, "players": _table.selection.duplicate()}
			if _picked(0) == &"":
				answer = {"none": true}
		InfoKinds.IDENTITY when _question["may_be_false"]:
			answer = {"player": _question["info"]["subject"], "reveal": answer}
		InfoKinds.GRIMOIRE:
			answer = _lies
	return answer


func _on_confirm() -> void:
	answered.emit(_question["number"], _answer())
