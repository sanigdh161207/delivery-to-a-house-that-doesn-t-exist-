extends Node3D
## Visual adapter for the existing encounter director. Never moves its owner.

const RIG = preload("res://assets/ghost/model/CursedWoman.glb")
const CLIPS := {
	&"idle": &"Idle", &"peek": &"Peek", &"approach": &"Approach_Peek",
	&"reveal": &"Reveal", &"walk": &"Walk", &"chase": &"Chase",
	&"appear": &"Appear", &"disappear": &"Disappear", &"stagger": &"Hit_Stagger",
}
const APPEAR := [Vector2.ZERO, Vector2(0.16,0.03), Vector2(0.46,0.46), Vector2(0.78,0.88), Vector2.ONE]
const DISAPPEAR := [Vector2(0,1), Vector2(0.22,0.88), Vector2(0.54,0.46), Vector2(0.84,0.03), Vector2(1,0)]

var clips: AnimationPlayer
var surfaces: Array[StandardMaterial3D] = []
var active_clip: StringName = &""
var opacity := -1.0

func _ready() -> void:
	var model := RIG.instantiate() as Node3D
	model.scale = Vector3.ONE * 0.71
	add_child(model)
	clips = model.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer
	for clip in [&"Idle", &"Walk", &"Chase"]:
		clips.get_animation(clip).loop_mode = Animation.LOOP_LINEAR
	for mesh in model.find_children("*", "MeshInstance3D", true, false):
		for index in mesh.mesh.get_surface_count():
			var material := mesh.get_active_material(index).duplicate() as StandardMaterial3D
			# The face remains in shadow. The capture still uses its original image.
			if material.resource_name.begins_with("Eye") or material.resource_name.begins_with("Face"):
				material.albedo_color = Color("272020")
				material.emission_enabled = false
			surfaces.append(material)
			mesh.set_surface_override_material(index, material)
	hide()

func _fade(keys: Array, time: float) -> float:
	for index in range(1, keys.size()):
		var start: Vector2 = keys[index - 1]
		var end: Vector2 = keys[index]
		if time <= end.x:
			return lerpf(start.y, end.y, inverse_lerp(start.x, end.x, time))
	return keys[-1].y

func _set_opacity(alpha: float) -> void:
	if is_equal_approx(alpha, opacity):
		return
	opacity = alpha
	for material in surfaces:
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_HASH if alpha < 0.999 else BaseMaterial3D.TRANSPARENCY_DISABLED
		var color := material.albedo_color
		color.a = alpha
		material.albedo_color = color

func sync(director, camera: Camera3D, motion: Vector3, stage: int, dark: bool) -> void:
	visible = stage >= 2 and (director.visible or director.returning)
	if !visible:
		if active_clip != &"":
			clips.stop()
			active_clip = &""
		return
	var clip: StringName = CLIPS[director.animation]
	var frame_count: int = director.sprite_frames.get_frame_count(director.animation)
	var phase: float = clampf((director.frame + director.frame_progress) / frame_count, 0.0, 1.0)
	if !director.is_playing() and clip == &"Peek":
		phase = 1.0
	var anim := clips.get_animation(clip)
	if clip != active_clip:
		active_clip = clip
		clips.play(clip)
		clips.pause()
	# Sample the rig on the director's clock, so authored reveals, holds and
	# transitions keep the old timings without two competing state machines.
	clips.seek(anim.length * phase, true)
	_set_opacity(_fade(APPEAR,phase) if clip == &"Appear" else (_fade(DISAPPEAR,phase) if clip == &"Disappear" else 1.0))
	position = Vector3(director.position.x, 0, 0)
	var away := global_position - camera.global_position
	var facing := away
	if dark and Vector2(motion.x, motion.z).length_squared() > 0.000001:
		facing = motion
	elif clip == &"Walk":
		facing = Vector3.RIGHT
	var at_door: bool = director.priority == director.Priority.DOOR
	if at_door:
		var side := -1.0 if director.flip_h else 1.0
		var right := camera.global_basis.x
		right.y = 0.0
		var visual_right := right.normalized() * side
		# Anchor the clip's final position at the tested reveal point. Its own
		# root bone supplies the lateral peek. Keep that motion out of the AI.
		global_position = get_parent().global_position + right.normalized() * (director.jamb + side * 0.21)
		facing = visual_right.cross(Vector3.UP)
	elif !dark and clip == &"Idle" and !is_zero_approx(director.lean):
		var right := camera.global_basis.x
		right.y = 0.0
		global_position += right.normalized() * director.lean
	if Vector2(facing.x, facing.z).length_squared() > 0.000001:
		global_rotation.y = atan2(facing.x, facing.z)
	# Imported poses stay on the same floor as the active spirit.
	if visible and director.shadow != null:
		director.shadow.global_position = global_position + Vector3.UP * 0.026

func capture() -> void:
	# The opaque capture overlay owns the jumpscare and its original timing.
	hide()
	clips.stop()
	active_clip = &""
