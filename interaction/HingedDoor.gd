extends Node3D

var body: StaticBody3D
var leaf: Node3D
var closed_yaw := 0.0
var open_yaw := 0.0
var width := 1.0
var opened := false
var moving := false


func configure(visual: Node3D, collider: StaticBody3D, span: float, start: bool,
		closed_angle: float, open_angle: float) -> void:
	leaf = visual
	body = collider
	width = span
	closed_yaw = closed_angle
	open_yaw = open_angle
	opened = start
	rotation.y = open_yaw if opened else closed_yaw


func aim_point(settled := false) -> Vector3:
	var point := Vector3(width*.59,1.18,0)
	if settled:
		point = point.rotated(Vector3.UP,(open_yaw if opened else closed_yaw)-rotation.y)
	return to_global(point)


func toggle(player: Node3D, entity: Node3D) -> bool:
	if moving or _sweeps(player) or (is_instance_valid(entity) and _sweeps(entity)):
		return false
	opened = !opened
	moving = true
	var swing := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	swing.tween_property(self,"rotation:y",open_yaw if opened else closed_yaw,.36)
	swing.tween_callback(func(): moving = false)
	return true


func _sweeps(actor: Node3D) -> bool:
	var offset := actor.global_position-global_position
	if absf(offset.y) > 1.7:
		return false
	var ground := Vector2(offset.x,offset.z)
	var arc := Vector2.from_angle(-closed_yaw).angle_to(Vector2.from_angle(-open_yaw))
	var angle := Vector2.from_angle(-closed_yaw).angle_to(ground)
	return ground.length() < width+.24 and angle >= minf(0,arc)-.33 and angle <= maxf(0,arc)+.33
