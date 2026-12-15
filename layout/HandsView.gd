extends RefCounted

const ARMS = preload("res://assets/player/drillimpact/Arms.glb")
const TORCH = preload("res://assets/environment/05 Gameplay/Flashlight - retro.glb")
const ARM_SCALE := .83
const REST := Vector3(0,-.085,-.12)

var pivot: Node3D
var model: Node3D
var skeleton: Skeleton3D
var right_grip: Node3D
var left_grip: Node3D
var left_item: Node3D
var item := ""
var right_visible := true
var left_visible := true


func install(house: Node3D) -> void:
	pivot = house.hands
	pivot.position = REST
	model = ARMS.instantiate() as Node3D
	pivot.add_child(model)
	model.scale = Vector3.ONE*ARM_SCALE
	model.rotation.y = PI
	house._filter(model)
	skeleton = model.find_children("*","Skeleton3D",true,false)[0] as Skeleton3D
	_pose_carry()
	var eye := skeleton.get_bone_global_pose(skeleton.find_bone("camera")).origin
	model.position.y = -eye.y*ARM_SCALE
	_viewmodel_layers(model)
	right_grip = _torch_socket()
	left_grip = _grip("L",Vector3(0,.018,.016))
	var flashlight: Node3D = house._fit(TORCH,"HeldTorch",Vector3.ZERO,Vector3(.205,.064,.064))
	flashlight.reparent(right_grip,false)
	flashlight.position.x = .023
	_viewmodel_layers(flashlight)
	var fill := OmniLight3D.new()
	fill.position = Vector3(0,-.12,-.12)
	fill.omni_range = .79
	fill.light_energy = .28
	fill.light_color = Color.from_hsv(.09,.20,.78)
	fill.light_cull_mask = 2
	house.camera.add_child(fill)
	house.beam.visibility_changed.connect(func(): fill.visible = house.beam.visible)


func _pose_carry() -> void:
	# Sample the pack's left grab and right fist without running a weapon animation.
	var animation := model.find_children("*","AnimationPlayer",true,false)[0] as AnimationPlayer
	animation.play(&"grab_L")
	animation.seek(.33,true)
	var offhand := {}
	for bone in skeleton.get_bone_count():
		if skeleton.get_bone_name(bone).ends_with(".L"):
			offhand[bone] = skeleton.get_bone_pose(bone)
	animation.play(&"knife_idle")
	animation.seek(.12,true)
	animation.stop(true)
	for bone in offhand:
		skeleton.set_bone_pose(bone,offhand[bone])
	_shift_bone("shoulder.L",Vector3(.10,-.047,0))


func _shift_bone(name: String, displacement: Vector3) -> void:
	var bone := skeleton.find_bone(name)
	var parent := skeleton.get_bone_global_pose(skeleton.get_bone_parent(bone))
	var local_offset := parent.basis.inverse()*displacement
	skeleton.set_bone_pose_position(bone,skeleton.get_bone_pose_position(bone)+local_offset)
	skeleton.force_update_all_bone_transforms()


func _finger_center(finger: String, palm: String) -> Vector3:
	var center := _bone_pose("palm."+palm+".R").origin
	for joint in ["01","02","03"]:
		center += _bone_pose("f_"+finger+"."+joint+".R").origin
	return center*.25


func _bone_pose(name: String) -> Transform3D:
	return skeleton.get_bone_global_pose(skeleton.find_bone(name))


func _turn_bone(name: String, turn: Quaternion) -> void:
	var bone := skeleton.find_bone(name)
	var pose := skeleton.get_bone_global_pose(bone)
	var parent := skeleton.get_bone_global_pose(skeleton.get_bone_parent(bone))
	skeleton.set_bone_pose_rotation(bone,(parent.basis.inverse()*Basis(turn)*pose.basis).get_rotation_quaternion())
	skeleton.force_update_all_bone_transforms()


func _torch_socket() -> Node3D:
	# The shaft crosses the fingers from the little finger to the index finger.
	# Turn the forearm and wrist together before seating it inside the closed grip.
	var direction := _finger_center("pinky","04").direction_to(_finger_center("index","01"))
	var forward := Vector3(.28,.018,.96).normalized()
	var turn := Quaternion(direction,forward)
	var elbow_turn := Quaternion.IDENTITY.slerp(turn,.30)
	_turn_bone("forearm.R",elbow_turn)
	_turn_bone("hand.R",turn*elbow_turn.inverse())
	_shift_bone("shoulder.R",Vector3(.095,.069,.055))
	var axis := _finger_center("pinky","04").direction_to(_finger_center("index","01"))
	var center := _finger_center("middle","02").lerp(_finger_center("ring","03"),.15)
	var side := axis.cross(Vector3.UP).normalized()
	var socket_frame := Transform3D(Basis(axis,side.cross(axis),side).scaled(Vector3.ONE/ARM_SCALE),center)
	var attachment := BoneAttachment3D.new()
	attachment.bone_name = &"hand.R"
	skeleton.add_child(attachment)
	var socket := Node3D.new()
	attachment.add_child(socket)
	socket.transform = _bone_pose("hand.R").affine_inverse()*socket_frame
	return socket


func _grip(side: String, offset: Vector3) -> Node3D:
	var knuckle := skeleton.get_bone_global_pose(skeleton.find_bone("f_middle.01."+side)).origin
	var palm := skeleton.get_bone_global_pose(skeleton.find_bone("palm.02."+side)).origin
	var grip := Node3D.new()
	model.add_child(grip)
	grip.position = palm.lerp(knuckle,.57)+offset
	grip.scale = Vector3.ONE/ARM_SCALE
	return grip


func _set_arm_visible(side: String, grip: Node3D, shown: bool) -> void:
	var shoulder := skeleton.find_bone("shoulder."+side.to_upper())
	skeleton.set_bone_pose_scale(shoulder,Vector3.ONE*(1.0 if shown else .001))
	grip.visible = shown


func _viewmodel_layers(root: Node3D) -> void:
	for part in root.find_children("*","GeometryInstance3D",true,false):
		part.layers = 2
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func equip(house: Node3D, next: String) -> void:
	if item == next or !is_instance_valid(left_grip):
		return
	item = next
	if is_instance_valid(left_item):
		left_item.hide()
		left_item.queue_free()
		left_item = null
	if !next.is_empty():
		left_item = house._make_item_visual(left_grip,next,true)
		left_item.rotation.z = deg_to_rad(-16)
		if next == "basement_key":
			left_item.position += Vector3(0,.009,.025)
			left_item.rotation.y = deg_to_rad(-34)
		elif next in ["painting","mask","wine"]:
			left_item.position.y += .036
		_viewmodel_layers(left_item)


func refresh(has_torch: bool, _blackout: bool, equipped: String) -> void:
	if !is_instance_valid(model):
		return
	var holding_item := !equipped.is_empty()
	if right_visible != has_torch:
		right_visible = has_torch
		_set_arm_visible("r",right_grip,right_visible)
	if left_visible != holding_item:
		left_visible = holding_item
		_set_arm_visible("l",left_grip,left_visible)
	pivot.visible = right_visible or left_visible


func move(view: RefCounted, amount: float) -> void:
	var offset: Vector3 = view.hand_offset*amount
	var tilt: Vector3 = view.hand_tilt*amount
	pivot.position = REST+offset+Vector3(.09,-.10,.06)*view.torch_recoil*amount
	pivot.rotation = tilt
