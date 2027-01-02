class_name HintButton
extends Button

## A button that says its name, its key and what it does when you point at it. Looks the key up
## each time, so it's still right after someone changed it.

@export var title: String
## The name of its key in the Input Map, such as one of the [InputActions].
@export var action: StringName
@export var description: String


func _get_tooltip(_at_position: Vector2) -> String:
	var key := _key_name()
	var heading := title if key == "" else "%s (%s)" % [title, key]
	return heading + "\n" + description


## Empty if it has no key.
func _key_name() -> String:
	for event in InputMap.action_get_events(action):
		if event is InputEventKey:
			return event.as_text()
	return ""
