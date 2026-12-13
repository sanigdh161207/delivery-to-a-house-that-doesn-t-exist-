extends VBoxContainer

const AMBER := Color("edc16f")

var caption := Label.new()
var gauge := ProgressBar.new()
var mask := Label.new()


func _ready() -> void:
	position = Vector2(254,191)
	custom_minimum_size.x = 132
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_constant_override("separation",3)
	_style_caption(caption,AMBER)
	add_child(caption)
	gauge.max_value = 1.0
	gauge.step = 0.0
	gauge.show_percentage = false
	gauge.custom_minimum_size.y = 3
	gauge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var fill := StyleBoxFlat.new()
	fill.bg_color = AMBER
	var track := StyleBoxFlat.new()
	track.bg_color = Color("342a20")
	gauge.add_theme_stylebox_override("fill",fill)
	gauge.add_theme_stylebox_override("background",track)
	add_child(gauge)
	_style_caption(mask,Color("c1c9e2"))
	add_child(mask)
	hide()


func _style_caption(label: Label, ink: Color) -> void:
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size",11)
	label.add_theme_color_override("font_color",ink)
	label.add_theme_constant_override("outline_size",4)


func refresh(available: bool, dark: bool, charge: float, spares: int, mask_hint := "", fading := false) -> void:
	visible = available or !mask_hint.is_empty()
	if !visible:
		return
	caption.visible = available
	gauge.visible = available
	var state := "Torch"
	if dark:
		state = "Torch off"
	elif fading:
		state = "Torch fading"
	caption.text = "%s  ·  %d %s" % [state,spares,"cell" if spares == 1 else "cells"]
	caption.modulate.a = .72 if dark else 1.0
	gauge.value = 0.0 if dark else clampf(charge,0.0,1.0)
	mask.visible = !mask_hint.is_empty()
	mask.text = mask_hint
