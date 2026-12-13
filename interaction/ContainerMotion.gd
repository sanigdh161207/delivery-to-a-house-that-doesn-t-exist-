extends Node

var prop: Node3D
var parts := {}
var _swing: Tween


func install(container: Node3D) -> void:
	prop = container
	var model := prop.get_node("Model")
	if model.find_child("Door_-1",true,false):
		_kitchen_door(model,"-1",Vector3(-.48,0,.243),-70)
		_kitchen_door(model,"1",Vector3(.48,0,.243),70)
		return
	var drawer := model.find_child("drawer",true,false) as Node3D
	if drawer:
		_slide(drawer,.26)
		return
	for door_name in ["doorLeft","doorRight","door"]:
		var door := model.find_child(door_name,true,false) as Node3D
		if door:
			parts[door] = [NodePath("rotation:y"),door.rotation.y,deg_to_rad(70 if door_name == "doorRight" else -72)]


func _kitchen_door(model: Node, side: String, corner: Vector3, angle: float) -> void:
	var hinge := Node3D.new()
	prop.add_child(hinge)
	hinge.position = corner
	for prefix in ["Door_","Pull_"]:
		var piece := model.find_child(prefix+side,true,false) as Node3D
		piece.reparent(hinge,true)
	parts[hinge] = [NodePath("rotation:y"),0.0,deg_to_rad(angle)]


func _slide(drawer: Node3D, distance: float) -> void:
	var direction := prop.global_basis.z*distance
	var travel := drawer.get_parent_node_3d().global_basis.inverse()*direction
	parts[drawer] = [NodePath("position"),drawer.position,travel]


func set_open(opened: bool) -> void:
	if parts.is_empty():
		return
	if is_instance_valid(_swing):
		_swing.kill()
	_swing = create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	for part in parts:
		var values: Array = parts[part]
		_swing.tween_property(part,values[0],values[1]+values[2] if opened else values[1],.24)
