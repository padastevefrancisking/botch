class_name StepButton
extends Button

## A button that changes as soon as it's pressed, or that appears where another one just was. The
## second half of a double click would do something nobody has read yet, so it does nothing.


func _gui_input(event: InputEvent) -> void:
	var click := event as InputEventMouseButton
	if click != null and click.double_click:
		accept_event()
