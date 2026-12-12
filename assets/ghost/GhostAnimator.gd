extends AnimatedSprite3D

# Only presentation lives here. The parent owns the world position and pursuit.
const PACK: SpriteFrames = preload("res://assets/ghost/CursedWoman.tres")
const CLIPS = [&"idle", &"peek", &"approach", &"reveal", &"walk", &"chase", &"disappear", &"appear", &"stagger"]
const METRES_PER_PIXEL = 1.8 / 120.0
enum Priority { REST, SCRIPT, DOOR, PURSUIT, CAPTURE }
signal lunge_finished

static var masked: SpriteFrames
var priority = Priority.REST
var rear: Sprite3D
var shadow: MeshInstance3D
var preview = false
var returning = false
var elapsed = 0.0
var cooldown = 0.0
var threshold = Vector3.ZERO
var peek_distance = 0.0
var lean = 0.0
var jamb = 0.0
var intro_done = false

# Build a shared, non-destructive hair mask. The Piskel palette uses two bright
# colours for eyes and exposed skin. Only the upper part needs concealing.
static func concealed_frames() -> SpriteFrames:
	if masked != null:
		return masked
	masked = SpriteFrames.new()
	masked.remove_animation(&"default")
	for clip in CLIPS:
		masked.add_animation(clip)
		masked.set_animation_speed(clip, PACK.get_animation_speed(clip))
		masked.set_animation_loop(clip, PACK.get_animation_loop(clip))
		var strip: AtlasTexture = PACK.get_frame_texture(clip,0)
		var img = strip.atlas.get_image()
		if img.is_compressed():
			img.decompress()
		for y in 50:
			for x in img.get_width():
				var c = img.get_pixel(x,y)
				if c.a > 0 and c.r8 >= 100:
					var hair = Color("231817") if x % 6 < 4 else Color("382825")
					hair.a = c.a
					img.set_pixel(x,y,hair)
		var texture = ImageTexture.create_from_image(img)
		for i in PACK.get_frame_count(clip):
			var tile: AtlasTexture = PACK.get_frame_texture(clip,i).duplicate()
			tile.atlas = texture
			masked.add_frame(clip,tile)
	return masked

func _ready():
	sprite_frames = PACK if preview else concealed_frames()
	texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	no_depth_test = false
	shaded = true
	pixel_size = METRES_PER_PIXEL
	if !preview:
		modulate = Color(1.35,1.3,1.3)
	# The bottom two rows are empty in all nine strips. Keep the same pivot
	# for every frame, including authored leans and the two transparent frames.
	position.y = 62.0 * pixel_size
	frame_changed.connect(_on_frame)
	animation_finished.connect(_on_finished)
	play(&"idle")

func _request(clip: StringName, rank: int):
	if rank < priority or (rank == priority and animation == clip):
		return
	priority = rank
	elapsed = 0.0
	play(clip)

func _on_frame():
	if preview:
		return
	if priority == Priority.PURSUIT and animation == &"chase" and frame >= 4:
		set_frame_and_progress(0,0.0)
	if returning and rear and animation == &"idle":
		# The two-pixel breathing rhythm of the new idle drives the old rear art.
		var h = 1.77 if frame in [1,2] else 1.8
		rear.scale.y = h / 1.8
		rear.position.y = h * 0.5

func _on_finished():
	if preview:
		return
	match animation:
		&"appear":
			_request(&"idle",Priority.SCRIPT)
		&"disappear":
			intro_done = true
			hide()
			shadow.hide()
		&"approach":
			_request(&"reveal",Priority.DOOR)
		&"reveal":
			# Carry the final authored 14-pixel step into the idle pose.
			lean += (-14 if flip_h else 14) * pixel_size
			_rest(false)
		&"chase":
			if priority == Priority.CAPTURE:
				lunge_finished.emit()

func _rest(back: bool):
	priority = Priority.REST
	returning = back
	rear.visible = back
	visible = !back
	shadow.show()
	elapsed = 0
	play(&"idle")
	if back:
		_on_frame()

func manifest():
	# A short walk ends at the normal spawn. Only the visual layer moves.
	position.x = -0.92
	shadow.position.x = position.x
	shadow.hide()
	rear.hide()
	show()
	_request(&"appear",Priority.SCRIPT)

func _intro():
	if intro_done:
		return
	if animation == &"appear":
		shadow.visible = frame >= 2
	elif animation == &"idle" and elapsed >= 1.4:
		_request(&"walk",Priority.SCRIPT)
	elif animation == &"walk":
		position.x = -0.92 * (1.0 - smoothstep(0.0,1.5,elapsed))
		shadow.position.x = position.x
		if elapsed >= 1.5:
			_request(&"disappear",Priority.SCRIPT)
	elif animation == &"disappear":
		shadow.visible = frame < 2

func _clear_pose():
	position.x = 0
	shadow.position.x = 0
	shadow.position.z = 0
	lean = 0.0
	offset.x = 0
	flip_h = false
	returning = false
	rear.hide()
	show()

func pursue():
	if priority >= Priority.PURSUIT:
		return
	_clear_pose()
	_request(&"chase",Priority.PURSUIT)

func lunge():
	if priority == Priority.CAPTURE:
		return
	pursue()
	priority = Priority.CAPTURE
	set_frame_and_progress(4,0.0)

# Intersect the view cones through BOTH faces of the one-metre-deep opening.
# Place the lean against the projected jamb, never move the navigating body.
func _try_door(cam: Camera3D, openings: Array, body: CharacterBody3D):
	var eye = cam.global_position
	var foot = get_parent().global_position
	var right = cam.global_basis.x
	if absf(right.x) < 0.75 or eye.distance_to(foot) > 8.5:
		return
	for door in openings:
		var dz = foot.z - door.z
		if absf(dz) < 0.52 or absf(dz) > 1.65 or (eye.z-door.z)*dz >= 0:
			continue
		if absf(eye.z-door.z) < 1.45 or absf(foot.x-door.x) > 0.6:
			continue
		var left = -INF
		var high = INF
		for face in [-0.5,0.5]:
			var ratio = (foot.z-eye.z)/(door.z+face-eye.z)
			left = maxf(left,eye.x+(door.x-0.47-eye.x)*ratio)
			high = minf(high,eye.x+(door.x+0.47-eye.x)*ratio)
		if high-left < 0.66:
			continue
		var side = 1.0 if foot.x <= (left+high)*0.5 else -1.0
		var edge = left if side > 0 else high
		var head = Vector3(edge+side*0.09,1.52,foot.z)
		if absf(head.x-foot.x) > 0.78 or !cam.is_position_in_frustum(head):
			continue
		var ray = PhysicsRayQueryParameters3D.create(eye,head)
		ray.exclude = [body.get_rid()]
		if !cam.get_world_3d().direct_space_state.intersect_ray(ray).is_empty():
			continue
		_clear_pose()
		flip_h = side * right.x < 0
		jamb = (head.x-foot.x) * right.x
		threshold = door
		peek_distance = absf(eye.z-door.z)
		cooldown = 12
		_request(&"peek",Priority.DOOR)
		return

func tick(dt: float, stage: int, darkness: bool, cam: Camera3D, openings: Array, body: CharacterBody3D):
	elapsed += dt
	cooldown = maxf(0.0,cooldown-dt)
	if stage < 2 or priority == Priority.CAPTURE:
		return
	if stage < 4:
		_intro()
		return
	if darkness:
		pursue()
		return
	if priority == Priority.PURSUIT:
		_clear_pose()
		_rest(true)
		return
	if priority == Priority.SCRIPT:
		_clear_pose()
		_rest(false)
	if priority == Priority.REST:
		lean = move_toward(lean,0.0,dt*0.76)
		if cooldown <= 0 and elapsed > 0.48:
			_try_door(cam,openings,body)
	if priority == Priority.DOOR and animation == &"peek":
		# Ease the first pose from idle before holding at the jamb. The art
		# starts with feet 36 pixels to the left of its frame centre.
		var initial = (-36.0 if flip_h else 36.0)*pixel_size
		lean = lerpf(initial,jamb,smoothstep(0.0,0.32,elapsed))
	if priority == Priority.DOOR and animation == &"peek" and !is_playing():
		var distance = absf(cam.global_position.z-threshold.z)
		if distance < peek_distance-0.32 or distance < 1.55:
			_request(&"approach",Priority.DOOR)
		elif elapsed > 2.6:
			_request(&"approach",Priority.DOOR)
	offset.x = lean / pixel_size
	var feet = 0.0
	if animation == &"peek":
		feet = -36
	elif animation == &"approach":
		feet = [-32,-24,-14,0][frame]
	elif animation == &"reveal":
		feet = [0,4,12,14][frame]
	var shift = cam.global_basis.x * (lean + (-feet if flip_h else feet)*pixel_size)
	shadow.global_position = get_parent().global_position + shift + Vector3.UP*0.026
