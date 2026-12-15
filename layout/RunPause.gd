extends CanvasLayer

signal settings_changed(look_speed: float, brightness: float, reduced_effects: bool)

const SETTINGS_PATH := "user://delivery-settings.cfg"
const INK := Color("efe0c4")
const AMBER := Color("e5b76c")

var look_speed := HSlider.new()
var brightness := HSlider.new()
var volume := HSlider.new()
var reduced_effects := CheckButton.new()
var backdrop := ColorRect.new()
var resume_button := Button.new()
var _dirty := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 120
	add_child(backdrop)
	backdrop.color = Color(0.025,0.023,0.032,.92)
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center := CenterContainer.new()
	backdrop.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var panel := PanelContainer.new()
	panel.custom_minimum_size.x = 320
	var style := StyleBoxFlat.new()
	style.bg_color = Color("1c191c")
	style.border_color = Color("705a3e")
	style.set_border_width_all(1)
	for side in [SIDE_LEFT,SIDE_TOP,SIDE_RIGHT,SIDE_BOTTOM]:
		style.set_content_margin(side,16)
	panel.add_theme_stylebox_override("panel",style)
	center.add_child(panel)
	var rows := VBoxContainer.new()
	rows.add_theme_constant_override("separation",6)
	panel.add_child(rows)

	var title := Label.new()
	title.text = "Delivery paused"
	title.add_theme_color_override("font_color",AMBER)
	title.add_theme_font_size_override("font_size",23)
	rows.add_child(title)
	_add_slider(rows,look_speed,"Mouse sensitivity",.4,2.0,.05,1.0)
	_add_slider(rows,brightness,"Brightness",.65,1.65,.05,1.0)
	_add_slider(rows,volume,"Master volume",0,1,.05,1.0)
	reduced_effects.text = "Reduced camera effects"
	rows.add_child(reduced_effects)
	var controls := Label.new()
	controls.text = "WASD Move   Shift Sprint   E Interact   Q Use item   F Recharge"
	controls.add_theme_font_size_override("font_size",12)
	rows.add_child(controls)

	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation",8)
	rows.add_child(actions)
	var restart := Button.new()
	for button in [resume_button,restart]:
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.custom_minimum_size.y = 29
		actions.add_child(button)
	resume_button.text = "Resume"
	resume_button.pressed.connect(close)
	restart.text = "Restart run"
	restart.pressed.connect(_restart)
	_load_settings()
	for slider in [look_speed,brightness,volume]:
		slider.value_changed.connect(func(_value: float): _change_settings())
	reduced_effects.toggled.connect(func(_checked: bool): _change_settings())
	hide()
	_apply_settings()


func _add_slider(rows: VBoxContainer, slider: HSlider, caption: String, lower: float,
		upper: float, step: float, initial: float) -> void:
	var label := Label.new()
	label.text = caption
	label.add_theme_color_override("font_color",INK)
	label.add_theme_font_size_override("font_size",13)
	rows.add_child(label)
	slider.min_value = lower
	slider.max_value = upper
	slider.step = step
	slider.value = initial
	slider.custom_minimum_size.y = 16
	rows.add_child(slider)


func open() -> void:
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	show()
	resume_button.grab_focus()


func close() -> void:
	_save_settings()
	hide()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	get_tree().paused = false


func _restart() -> void:
	close()
	get_tree().reload_current_scene()


func _input(event: InputEvent) -> void:
	if visible and event is InputEventKey and event.pressed and !event.echo and event.keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		close()


func _change_settings() -> void:
	_dirty = true
	_apply_settings()


func _apply_settings() -> void:
	var master := AudioServer.get_bus_index("Master")
	AudioServer.set_bus_volume_db(master,linear_to_db(maxf(volume.value,.001)))
	AudioServer.set_bus_mute(master,is_zero_approx(volume.value))
	settings_changed.emit(look_speed.value,brightness.value,reduced_effects.button_pressed)


func _load_settings() -> void:
	var settings := ConfigFile.new()
	if settings.load(SETTINGS_PATH) != OK:
		return
	look_speed.set_value_no_signal(float(settings.get_value("options","sensitivity",1.0)))
	brightness.set_value_no_signal(float(settings.get_value("options","brightness",1.0)))
	volume.set_value_no_signal(float(settings.get_value("options","volume",1.0)))
	reduced_effects.set_pressed_no_signal(bool(settings.get_value("options","reduce_effects",false)))


func _save_settings() -> void:
	if !_dirty:
		return
	var settings := ConfigFile.new()
	settings.set_value("options","sensitivity",look_speed.value)
	settings.set_value("options","brightness",brightness.value)
	settings.set_value("options","volume",volume.value)
	settings.set_value("options","reduce_effects",reduced_effects.button_pressed)
	var result := settings.save(SETTINGS_PATH)
	if result == OK:
		_dirty = false
	else:
		push_warning("Could not save delivery settings: %s" % error_string(result))
