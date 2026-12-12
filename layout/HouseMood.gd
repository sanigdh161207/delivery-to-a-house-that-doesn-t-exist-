extends Node

const VIGNETTE = preload("res://demo_art/vignette.gdshader")
const WARP = preload("res://layout/SignalWarp.gdshader")
const LIT_FOG := Color("241e22")
const DARK_FOG := Color("080b12")

var environment: Environment
var recovery: ColorRect
var warp: ColorRect
var _warp_material := ShaderMaterial.new()
var _transition: Tween
var _was_dark := false
var _warp_left := 0.0
var _warp_duration := 1.0
var _warp_intensity := 0.0

func install(hud: CanvasLayer, world: Environment) -> void:
	environment = world
	world.fog_enabled = true
	world.fog_light_color = LIT_FOG
	world.fog_light_energy = 1.0
	world.fog_density = .026
	warp = _layer(hud,0)
	_warp_material.shader = WARP
	warp.material = _warp_material
	warp.hide()
	var vignette := _layer(hud,1)
	var vignette_material := ShaderMaterial.new()
	vignette_material.shader = VIGNETTE
	vignette.material = vignette_material
	vignette.modulate.a = .55
	recovery = _layer(hud,2)
	recovery.hide()

func _layer(hud: CanvasLayer, index: int) -> ColorRect:
	var layer := ColorRect.new()
	layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(layer)
	layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hud.move_child(layer,index)
	return layer

func lighting(dark: bool, darkness: Color) -> void:
	if dark == _was_dark:
		return
	_was_dark = dark
	if is_instance_valid(_transition):
		_transition.kill()
	_transition = create_tween().set_parallel(true)
	_transition.tween_property(environment,"fog_light_color",DARK_FOG if dark else LIT_FOG,.22 if dark else .36)
	_transition.tween_property(environment,"fog_density",.035 if dark else .026,.36)
	if dark:
		recovery.hide()
		return
	recovery.color = darkness
	recovery.show()
	_transition.tween_property(recovery,"color:a",0.0,.27).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_transition.chain().tween_callback(recovery.hide)

func distort(seconds: float, pixels: float) -> void:
	if _warp_left > seconds and _warp_intensity > pixels:
		return
	_warp_left = seconds
	_warp_duration = seconds
	_warp_intensity = pixels
	warp.show()

func tick(delta: float) -> void:
	if _warp_left <= 0.0:
		return
	_warp_left = maxf(0.0,_warp_left-delta)
	if _warp_left == 0.0:
		warp.hide()
		return
	_warp_material.set_shader_parameter("intensity",_warp_intensity*_warp_left/_warp_duration)
	_warp_material.set_shader_parameter("phase",_warp_duration-_warp_left)

func clear() -> void:
	if is_instance_valid(_transition):
		_transition.kill()
	_warp_left = 0.0
	warp.hide()
	recovery.hide()
