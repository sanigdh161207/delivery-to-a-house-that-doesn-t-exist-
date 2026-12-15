extends ColorRect

enum Outcome { NONE, CANCELLED, COMPLETED }

const ENDINGS := {
	Outcome.CANCELLED: ["DELIVERY CANCELLED", "RECIPIENT ABSENT",
		"You reach the street alone. The King in Yellow remains sealed inside the house."],
	Outcome.COMPLETED: ["DELIVERY COMPLETED", "SIGNED FOR BY THE KING",
		"Your phone marks the order delivered. The King in Yellow steps onto the street beside you."],
}

var outcome := Outcome.NONE
var heading := Label.new()
var epilogue := Label.new()
var recipient := Label.new()
var seals := Label.new()


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	color = Color("0d0c10")
	var center := CenterContainer.new()
	add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var receipt := PanelContainer.new()
	var stock := StyleBoxFlat.new()
	stock.bg_color = Color("211b1a")
	stock.border_color = Color("887050")
	stock.set_border_width_all(1)
	for side in [SIDE_LEFT,SIDE_TOP,SIDE_RIGHT,SIDE_BOTTOM]:
		stock.set_content_margin(side,24)
	receipt.add_theme_stylebox_override("panel",stock)
	center.add_child(receipt)
	var rows := VBoxContainer.new()
	rows.custom_minimum_size.x = 360
	rows.add_theme_constant_override("separation",11)
	receipt.add_child(rows)

	var receipt_id := Label.new()
	receipt_id.text = "PIZZERIA     /     FINAL RECEIPT"
	receipt_id.add_theme_font_size_override("font_size",12)
	var restart := Label.new()
	restart.text = "R   Restart"
	for label in [receipt_id,heading,recipient,seals,epilogue,restart]:
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		rows.add_child(label)
	heading.add_theme_font_size_override("font_size",31)
	recipient.add_theme_font_size_override("font_size",14)
	recipient.add_theme_color_override("font_color",Color("efb66d"))
	seals.add_theme_font_size_override("font_size",13)
	seals.add_theme_color_override("font_color",Color("bcab94"))
	epilogue.add_theme_font_size_override("font_size",15)
	epilogue.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	restart.add_theme_font_size_override("font_size",12)
	restart.add_theme_color_override("font_color",Color("bcab94"))
	hide()


func finish(seals_broken: int, painting_mounted := false, reduced_effects := false) -> void:
	if outcome != Outcome.NONE:
		return
	outcome = Outcome.COMPLETED if seals_broken >= 2 else Outcome.CANCELLED
	var text: Array = ENDINGS[outcome]
	color = Color("140e10") if outcome == Outcome.COMPLETED else Color("12110e")
	heading.add_theme_color_override("font_color",Color("efb66d") if outcome == Outcome.COMPLETED else Color("e9cc87"))
	heading.text = text[0]
	recipient.text = text[1]
	seals.text = "%d / 3 seals broken" % seals_broken
	epilogue.text = text[2]
	if painting_mounted:
		epilogue.text += "\nThe receipt is signed in the same hand as the writing behind the painting."
	modulate.a = 1.0 if reduced_effects else 0.0
	show()
	if !reduced_effects:
		create_tween().tween_property(self,"modulate:a",1.0,.56)
