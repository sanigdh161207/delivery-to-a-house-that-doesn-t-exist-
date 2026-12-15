extends HBoxContainer

const Manager = preload("res://interaction/ContainerManager.gd")

var _panels: Array[PanelContainer] = []
var _labels: Array[Label] = []
var _equipped := StyleBoxFlat.new()
var _inactive := StyleBoxFlat.new()
var _previous: Array[String] = []
var _selected := -1


func _ready() -> void:
	set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	offset_left = -119
	offset_right = 119
	offset_top = -44
	offset_bottom = -12
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_constant_override("separation",8)
	_inactive.bg_color = Color(.075,.064,.052,.91)
	_inactive.border_color = Color("786c5b")
	_inactive.set_border_width_all(1)
	_equipped = _inactive.duplicate()
	_equipped.border_color = Color("e4c28a")
	for index in 2:
		var box := PanelContainer.new()
		box.mouse_filter = Control.MOUSE_FILTER_IGNORE
		box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		add_child(box)
		_panels.append(box)
		var label := Label.new()
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		label.add_theme_color_override("font_color",Color("ebd5b2"))
		label.add_theme_font_size_override("font_size",11)
		box.add_child(label)
		_labels.append(label)
	hide()


func refresh(items: Array[String], selected: int) -> void:
	if items != _previous or selected != _selected:
		_previous = items.duplicate()
		_selected = selected
		for index in _panels.size():
			var data: Dictionary = Manager.LOOT.get(items[index],{})
			_panels[index].add_theme_stylebox_override("panel",_equipped if index == selected else _inactive)
			_labels[index].text = "%d   %s" % [index+1,data.get("title","Empty")]
