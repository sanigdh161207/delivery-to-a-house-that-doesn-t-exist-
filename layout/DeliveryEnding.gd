extends ColorRect

enum Outcome { NONE, CANCELLED, COMPLETED }

const ENDINGS := {
	Outcome.CANCELLED: ["DELIVERY CANCELLED", "You escape alone. The King remains imprisoned."],
	Outcome.COMPLETED: ["DELIVERY COMPLETED", "You escape into the real world. The King escapes with you."],
}

var outcome := Outcome.NONE
var heading := Label.new()
var epilogue := Label.new()

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	color = Color("0d0c10")
	var center := CenterContainer.new()
	add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var rows := VBoxContainer.new()
	rows.custom_minimum_size.x = 440
	rows.add_theme_constant_override("separation",17)
	center.add_child(rows)
	var restart := Label.new()
	restart.text = "R   Restart"
	for label in [heading,epilogue,restart]:
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		rows.add_child(label)
	heading.add_theme_font_size_override("font_size",33)
	heading.add_theme_color_override("font_color",Color("e6c18e"))
	epilogue.add_theme_font_size_override("font_size",16)
	epilogue.add_theme_color_override("font_color",Color("ddd7ce"))
	restart.add_theme_font_size_override("font_size",13)
	restart.add_theme_color_override("font_color",Color("ac9a84"))
	hide()

func finish(seals_broken: int) -> void:
	if outcome != Outcome.NONE:
		return
	outcome = Outcome.COMPLETED if seals_broken >= 2 else Outcome.CANCELLED
	var text: Array = ENDINGS[outcome]
	color = Color("110e10") if outcome == Outcome.COMPLETED else Color("12110e")
	heading.add_theme_color_override("font_color",Color("efb66d") if outcome == Outcome.COMPLETED else Color("e9cc87"))
	heading.text = text[0]
	epilogue.text = text[1]
	modulate.a = 0.0
	show()
	create_tween().tween_property(self,"modulate:a",1.0,.62)
