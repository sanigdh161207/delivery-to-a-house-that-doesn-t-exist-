extends RefCounted

const STRIPS := {
	"generator": preload("res://assets/yellow_seal/Art/generator.png"),
	"mask": preload("res://assets/yellow_seal/Art/pallid_mask.png"),
	"painting": preload("res://assets/yellow_seal/Art/sacred_torn_painting.png"),
	"wine": preload("res://assets/yellow_seal/Art/sealed_wine.png"),
	"seal": preload("res://assets/yellow_seal/Art/yellow_seal.png"),
}
const FPS := {"generator":12.0, "mask":10.0, "painting":8.0, "wine":9.0, "seal":8.0}
const INK := {
	"generator": Color("d6aa62"), "mask": Color("b2bdce"),
	"painting": Color("e7c47a"), "wine": Color("d18973"),
}
static var _frames := {}


static func for_item(item: String) -> SpriteFrames:
	if _frames.has(item):
		return _frames[item]
	var frames := SpriteFrames.new()
	frames.rename_animation(&"default",&"touch")
	frames.add_animation(&"idle")
	frames.set_animation_speed(&"touch",FPS[item])
	frames.set_animation_loop(&"touch",false)
	for index in 7:
		var frame := AtlasTexture.new()
		frame.atlas = STRIPS[item]
		frame.region = Rect2(index*128,0,128,128)
		frame.filter_clip = true
		frames.add_frame(&"touch",frame)
		if index == 0:
			frames.add_frame(&"idle",frame)
	_frames[item] = frames
	return frames


static func place(prop: Node3D, item: String, origin: Vector3, pixel_size: float,
		billboard: BaseMaterial3D.BillboardMode) -> AnimatedSprite3D:
	prop.get_node("Model").hide()
	var sprite := AnimatedSprite3D.new()
	sprite.name = "ArtifactSprite"
	sprite.sprite_frames = for_item(item)
	sprite.animation = &"idle"
	sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	sprite.pixel_size = pixel_size
	sprite.position = origin
	sprite.billboard = billboard
	sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	sprite.alpha_scissor_threshold = .18
	prop.add_child(sprite)
	sprite.animation_finished.connect(func(): sprite.animation = &"idle")
	return sprite
