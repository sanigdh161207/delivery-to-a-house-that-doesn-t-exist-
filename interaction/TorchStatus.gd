extends VBoxContainer

const AMBER := Color("edc16f")

var caption := Label.new()
var gauge := ProgressBar.new()
var _last_dark := false
var _last_spares := -1

func _ready() -> void:
	position = Vector2(493,12)
	custom_minimum_size.x = 129
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_constant_override("separation",3)
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	caption.add_theme_font_size_override("font_size",11)
	caption.add_theme_color_override("font_color",AMBER)
	caption.add_theme_constant_override("outline_size",4)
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
	hide()

func refresh(available: bool, dark: bool, charge: float, spares: int) -> void:
	visible = available
	if !available:
		return
	modulate.a = .45 if dark else .93
	if dark != _last_dark or spares != _last_spares:
		caption.text = "%s  ·  %d %s" % ["Torch off" if dark else "Torch",spares,"cell" if spares == 1 else "cells"]
		_last_dark = dark
		_last_spares = spares
	gauge.value = 0.0 if dark else clampf(charge,0.0,1.0)
