class_name UiTween
extends RefCounted

## The small animations of the screens. Containers decide where their children go, so these only
## change size, turn, transparency and shader values, and always end as if nothing had moved.

const SHORT := 0.15

## Skips every animation and shows the end of it at once.
static var is_off := false


## [param control] fades in and grows slightly.
static func appear(control: Control) -> void:
	control.modulate.a = 1.0
	control.scale = Vector2.ONE
	if not _can_move(control):
		return

	control.modulate.a = 0.0
	control.pivot_offset = control.size / 2
	var tween := control.create_tween().set_parallel().set_ease(Tween.EASE_OUT)
	tween.tween_property(control, "modulate:a", 1.0, SHORT)
	tween.tween_property(control, "scale", Vector2.ONE, SHORT).from(Vector2.ONE * 0.96)


## [param control] fades in without moving, for something new in a list.
static func fade_in(control: Control) -> void:
	control.modulate.a = 1.0
	if _can_move(control):
		control.create_tween().tween_property(control, "modulate:a", 1.0, SHORT * 2).from(0.0)


## [param control] wobbles, because something was refused.
static func wobble(control: Control) -> void:
	control.rotation = 0.0
	if not _can_move(control):
		return

	control.pivot_offset = control.size / 2
	var tween := control.create_tween()
	for angle: float in [0.02, -0.02, 0.01, 0.0]:
		tween.tween_property(control, "rotation", angle, SHORT / 3)


## Moves the "progress" of the shader on [param item] from 0 to 1, then hides it.
static func play_shader(item: CanvasItem, seconds: float) -> void:
	item.visible = _can_move(item)
	if not item.visible:
		return

	var shader: ShaderMaterial = item.material
	shader.set_shader_parameter("progress", 0.0)
	var tween := item.create_tween()
	tween.tween_property(shader, "shader_parameter/progress", 1.0, seconds)
	tween.tween_callback(item.hide)


## Every button inside [param root] grows when pointed at, and shrinks when pressed. Not those that
## look like a row in a list, because they touch each other.
static func liven_buttons(root: Node) -> void:
	for button: Button in root.find_children("*", "Button", true, false):
		if button.theme_type_variation == &"Row":
			continue
		button.mouse_entered.connect(_resize.bind(button, 1.04))
		button.mouse_exited.connect(_resize.bind(button, 1.0))
		button.button_down.connect(_resize.bind(button, 0.96))
		button.button_up.connect(_resize.bind(button, 1.0))


static func _resize(button: Button, wanted: float) -> void:
	if button.disabled or not _can_move(button):
		button.scale = Vector2.ONE
		return

	button.pivot_offset = button.size / 2
	button.create_tween().tween_property(button, "scale", Vector2.ONE * wanted, SHORT / 2)


static func _can_move(item: CanvasItem) -> bool:
	return not is_off and item.is_inside_tree()
