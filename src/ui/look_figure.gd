class_name LookFigure
extends TextureRect

## The small figure of someone's character, facing us.

## What it says about them. Always written in words as well.
enum Effect {
	NONE,
	## Chosen, or pointed at.
	OUTLINE,
	## Away, or taken by someone else.
	GREY,
}

@export var outline: ShaderMaterial
@export var grey: ShaderMaterial

## A [Looks] id, or empty for nobody.
var look: StringName:
	set = _set_look
## Lies on the ground, in grey.
var is_dead := false:
	set = _set_is_dead
var effect := Effect.NONE:
	set = _set_effect


func _set_look(value: StringName) -> void:
	if value == look:
		return

	look = value
	_draw_look()


func _set_is_dead(value: bool) -> void:
	if value == is_dead:
		return

	is_dead = value
	effect = Effect.GREY if is_dead else Effect.NONE
	_draw_look()


func _draw_look() -> void:
	texture = null
	if look != &"":
		var frame := AtlasTexture.new()
		frame.atlas = Looks.sheet(look, "Dead" if is_dead else "Idle")
		frame.region = Rect2(Vector2.ZERO, Looks.FRAME)
		texture = frame


func _set_effect(value: Effect) -> void:
	effect = value
	material = {Effect.OUTLINE: outline, Effect.GREY: grey}.get(effect)
