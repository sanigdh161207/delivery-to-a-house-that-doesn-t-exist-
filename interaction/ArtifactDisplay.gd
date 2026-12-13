extends Control

const Art = preload("res://assets/yellow_seal/SealArt.gd")
const AURA = preload("res://interaction/ArtifactAura.gdshader")

var item_id := ""
var sprite := AnimatedSprite2D.new()
var seal := AnimatedSprite2D.new()
var aura := ShaderMaterial.new()
var _pulse: Tween


func _ready() -> void:
	custom_minimum_size = Vector2(0,122)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var field := ColorRect.new()
	field.mouse_filter = Control.MOUSE_FILTER_IGNORE
	field.material = aura
	aura.shader = AURA
	add_child(field)
	field.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for layer in [sprite,seal]:
		layer.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		add_child(layer)
	seal.sprite_frames = Art.for_item("seal")
	seal.scale = Vector2.ONE * .37
	seal.animation_finished.connect(seal.hide)
	sprite.animation_finished.connect(func(): sprite.animation = &"idle")
	resized.connect(_position_layers)
	hide()


func _position_layers() -> void:
	sprite.position = size * Vector2(.5,.49)
	seal.position = sprite.position + Vector2(97,-19)


func display(item: String, reduced: bool) -> void:
	if !Art.INK.has(item):
		item_id = ""
		hide()
		return
	if item_id != item:
		item_id = item
		sprite.sprite_frames = Art.for_item(item)
		sprite.animation = &"idle"
		seal.hide()
		aura.set_shader_parameter("release",0.0)
	aura.set_shader_parameter("ink",Art.INK[item])
	aura.set_shader_parameter("reduced_motion",reduced)
	show()


func touch(show_seal: bool) -> void:
	if !visible:
		return
	sprite.play(&"touch")
	sprite.set_frame_and_progress(0,0.0)
	if show_seal:
		seal.show()
		seal.play(&"touch")
		seal.set_frame_and_progress(0,0.0)
	if is_instance_valid(_pulse):
		_pulse.kill()
	if aura.get_shader_parameter("reduced_motion"):
		return
	aura.set_shader_parameter("release",1.0)
	_pulse = create_tween()
	_pulse.tween_method(func(value: float): aura.set_shader_parameter("release",value),1.0,0.0,.77)
