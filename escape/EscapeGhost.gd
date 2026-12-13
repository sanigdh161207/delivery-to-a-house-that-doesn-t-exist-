extends CharacterBody3D

const RIG = preload("res://assets/ghost/model/CursedWoman.glb")
enum State { BACK_IDLE, WALK_AWAY, CHASE, SCARE }

var state: State = State.BACK_IDLE
var player: AnimationPlayer
var rig: Node3D
var model_scene := RIG
var model_scale := .71

func make_rig(parent: Node3D) -> Node3D:
	var model := model_scene.instantiate() as Node3D
	model.scale = Vector3.ONE * model_scale
	parent.add_child(model)
	return model

static func animation_player(model: Node3D) -> AnimationPlayer:
	var wrapper := model.get_node_or_null("AnimationPlayer") as AnimationPlayer
	for node in model.find_children("*","AnimationPlayer",true,false):
		var candidate := node as AnimationPlayer
		if candidate == wrapper: continue
		var complete := true
		for clip in [&"Idle",&"Walk",&"Chase",&"Lunge",&"Peek",&"Approach_Peek",&"Crawl"]:
			if !candidate.has_animation(clip):
				complete = false
				break
		if complete:
			return candidate
	return wrapper

func _ready() -> void:
	rig = make_rig(self)
	for mesh in rig.find_children("*","MeshInstance3D",true,false):
		mesh.layers = 4
	player = animation_player(rig)
	for clip in [&"Idle", &"Walk", &"Chase"]:
		player.get_animation(clip).loop_mode = Animation.LOOP_LINEAR
	player.play(&"Idle")

func face(direction: Vector3, dt: float, speed: float) -> void:
	if Vector2(direction.x,direction.z).length_squared() > 0.000001:
		rig.rotation.y = rotate_toward(rig.rotation.y,atan2(direction.x,direction.z),speed*dt)

func back_to(viewer: Vector3, dt: float) -> void:
	var away := global_position-viewer
	if rig.basis.z.dot(Vector3(away.x,0,away.z).normalized()) < 0.68:
		face(away,1.0,TAU)
	else:
		face(away,dt,7.0)

func switch(next: State) -> void:
	if state == next:
		return
	state = next
	match state:
		State.BACK_IDLE: player.play(&"Idle",0.16)
		State.WALK_AWAY: player.play(&"Walk",0.18,0.64)
		State.CHASE: player.play(&"Chase",0.10)
		State.SCARE: player.play(&"Lunge")
