extends PanelContainer

const Manager = preload("res://interaction/ContainerManager.gd")
const ArtifactDisplay = preload("res://interaction/ArtifactDisplay.gd")
const PAPER = preload("res://assets/environment/visual_reset/HouseVisual_paper.jpg")

signal closed(id: String)

var active_id := ""
var primary := Label.new()
var artifact_art := ArtifactDisplay.new()
var reduced_effects := false
var detail := Label.new()
var mark := Label.new()
var controls := Label.new()
var panel := StyleBoxFlat.new()
var paper := StyleBoxTexture.new()
var artifact_panel := StyleBoxFlat.new()

func _ready() -> void:
	custom_minimum_size = Vector2(374,0)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.bg_color = Color("161823")
	panel.border_color = Color("a48a66")
	panel.set_border_width_all(1)
	artifact_panel.bg_color = Color("211b15")
	artifact_panel.border_color = Color("b58a4e")
	artifact_panel.set_border_width_all(1)
	artifact_panel.border_width_left = 3
	paper.texture = PAPER
	for side in [SIDE_LEFT,SIDE_TOP,SIDE_RIGHT,SIDE_BOTTOM]:
		panel.set_content_margin(side,16)
		paper.set_content_margin(side,19)
		artifact_panel.set_content_margin(side,16)
	var rows := VBoxContainer.new()
	rows.add_theme_constant_override("separation",11)
	add_child(rows)
	for label in [primary,detail,mark,controls]:
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		rows.add_child(label)
	rows.add_child(artifact_art)
	rows.move_child(artifact_art,1)
	primary.add_theme_font_size_override("font_size",20)
	detail.add_theme_font_size_override("font_size",15)
	mark.add_theme_font_size_override("font_size",21)
	controls.add_theme_font_size_override("font_size",13)
	close()

func inspect(id: String, slot: Dictionary, digit := "") -> void:
	active_id = id
	var item: String = slot.item
	var is_artifact := Manager.ARTIFACT_ROOMS.has(item)
	var data: Dictionary = Manager.CLUES.get(item,Manager.LOOT.get(item,{}))
	var is_document: bool = Manager.CLUES.has(item) or item == "note" or data.get("document",false)
	_style(is_document,is_artifact)
	artifact_art.display(item,reduced_effects)
	mark.hide()
	primary.text = slot.title if data.is_empty() else data.title
	controls.text = "E - CLOSE  /  ESC - CLOSE"
	if item.is_empty():
		detail.text = "Nothing useful inside."
	elif is_document and slot.resolved:
		detail.text = data.text
		if Manager.CLUES.has(item):
			mark.text = "%s  %s  /  %s" % [data.symbol,data.symbol_name,"Tune the TV" if digit.is_empty() else digit]
			mark.show()
	elif slot.resolved:
		detail.text = data.get("after","Already collected.")
		if is_artifact:
			mark.text = "Painting carried" if item == "painting" else "Seal broken"
			mark.show()
	else:
		detail.text = "A folded document inside the %s." % slot.title.to_lower() if is_document else data.text
		var action: String = "READ" if is_document else data.get("action","COLLECT")
		controls.text = "E - %s  /  ESC - CLOSE" % action
	show()

func read_inscription(inscription: String, sequence: String) -> void:
	read_document("Exit inscription",inscription + "\n\n" + sequence)

func read_document(title: String, text: String) -> void:
	active_id = ""
	_style(true,false)
	artifact_art.display("",reduced_effects)
	primary.text = title
	detail.text = text
	mark.hide()
	controls.text = "E - CLOSE  /  ESC - CLOSE"
	show()

func _style(document: bool, artifact: bool) -> void:
	add_theme_stylebox_override("panel",paper if document else (artifact_panel if artifact else panel))
	var ink := Color("302319") if document else Color("f0e8dd")
	var accent := Color("efc579")
	primary.add_theme_color_override("font_color",accent if artifact else ink)
	detail.add_theme_color_override("font_color",ink)
	mark.add_theme_color_override("font_color",Color("742d25") if document else accent)
	controls.add_theme_color_override("font_color",Color("5e4030") if document else accent)

func close() -> void:
	var previous := active_id
	active_id = ""
	if !previous.is_empty():
		closed.emit(previous)
	artifact_art.display("",reduced_effects)
	hide()
