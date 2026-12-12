extends CanvasLayer

const Animator = preload("res://assets/ghost/GhostAnimator.gd")
var sprite = Animator.new()
var title = Label.new()
var index := 0
var previous_pause := false

func _ready():
	if !OS.is_debug_build():
		queue_free()
		return
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 40
	previous_pause = get_tree().paused
	get_tree().paused = true
	var panel = SubViewportContainer.new()
	add_child(panel)
	panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var view = SubViewport.new()
	view.size = Vector2i(640,360)
	view.own_world_3d = true
	panel.add_child(view)
	var camera = Camera3D.new()
	camera.environment = Environment.new()
	camera.environment.background_mode = Environment.BG_COLOR
	camera.environment.background_color = Color("565565")
	camera.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	camera.environment.ambient_light_color = Color("ffe7cf")
	camera.environment.ambient_light_energy = 0.85
	camera.position = Vector3(0,0.95,2)
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 2.58
	view.add_child(camera)
	var key = DirectionalLight3D.new()
	key.rotation_degrees = Vector3(-26,-30,0)
	key.light_energy = 1.5
	view.add_child(key)
	sprite.preview = true
	view.add_child(sprite)
	add_child(title)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.size = Vector2(640,32)
	title.position.y = 8
	var help = Label.new()
	add_child(help)
	help.size = Vector2(640,32)
	help.position.y = 327
	help.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	help.text = "← / →   Cycle       Space   Replay       F6   Resume"
	select(0)

func select(step: int):
	index = posmod(index+step,Animator.CLIPS.size())
	var clip = Animator.CLIPS[index]
	sprite.stop()
	sprite.play(clip)
	title.text = "%02d   %s   ·   %d FPS" % [index+1, String(clip).capitalize(), sprite.sprite_frames.get_animation_speed(clip)]

func _input(event):
	if event is InputEventKey and event.pressed and !event.echo:
		match event.keycode:
			KEY_LEFT,KEY_UP: select(-1)
			KEY_RIGHT,KEY_DOWN: select(1)
			KEY_SPACE: select(0)
			KEY_F6:
				get_tree().paused = previous_pause
				queue_free()
	get_viewport().set_input_as_handled()
