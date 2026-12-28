class_name Fog
extends ColorRect

## Slow mist behind the main menu. Stands still with "Fewer animations".

## How long it has been moving, in seconds.
var time := 0.0


func _process(delta: float) -> void:
	if UiTween.is_off or not is_visible_in_tree():
		return
	time += delta
	(material as ShaderMaterial).set_shader_parameter("time", time)
