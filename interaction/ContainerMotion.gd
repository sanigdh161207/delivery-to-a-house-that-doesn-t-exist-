extends Node

const OPEN_TRUNK = preload("res://assets/environment/03 First floor - Storage/Storage trunk - open.glb")
const OPEN_BOX = preload("res://assets/environment/Kenney Furniture Kit/cardboardBoxOpen.glb")
const ARTICULATED_DRAWERS = preload("res://assets/environment/Kenney Furniture Kit/cabinetBedDrawer.glb")
const CABINET_WOOD = preload("res://assets/environment/Kenney Furniture Kit/Finishes/CabinetWood.tres")
const Bounds = preload("res://assets/environment/EnvironmentAssets.gd")

var prop: Node3D
var closed_model: Node3D
var open_model: Node3D
var parts := {}
var _part_tweens := {}
var opened_parts := {}
var hit_points := {}


func install(container: Node3D) -> void:
	prop = container
	var model := prop.get_node("Model") as Node3D
	if model.scene_file_path.get_file() == "Storage drawers.glb":
		model = _replace_drawers(model)
	closed_model = model
	if model.find_child("Door_-1",true,false):
		_kitchen_door(model,"-1",Vector3(-.48,0,.243),-70)
		_kitchen_door(model,"1",Vector3(.48,0,.243),70)
		return
	for child in model.find_children("*","Node3D",true,false):
		var part := child as Node3D
		var part_name := String(part.name).to_lower()
		if part_name.begins_with("drawer"):
			_slide(part,.26)
		elif part_name in ["doorleft","doorright","door"]:
			var angle := 70 if part_name == "doorright" else -72
			parts[part] = [NodePath("rotation:y"),part.rotation.y,deg_to_rad(angle)]

	if !parts.is_empty():
		return
	match model.scene_file_path.get_file():
		"Storage trunk - closed.glb": _install_open_model(OPEN_TRUNK)
		"cardboardBoxClosed.glb": _install_open_model(OPEN_BOX)


func can_open() -> bool:
	return !parts.is_empty() or is_instance_valid(open_model)


func _replace_drawers(original: Node3D) -> Node3D:
	# The original chest is a single baked mesh. Fit the installed articulated cabinet.
	var replacement := ARTICULATED_DRAWERS.instantiate() as Node3D
	var desired := _bounds(original)
	var source := _bounds(replacement)
	var factor := desired.size/source.size.max(Vector3.ONE*.001)
	var shift := desired.get_center()-source.get_center()*factor
	replacement.transform = Transform3D(Basis.from_scale(factor),shift)*replacement.transform
	original.name = "OriginalDrawers"
	original.hide()
	prop.add_child(replacement)
	for mesh: MeshInstance3D in replacement.find_children("*","MeshInstance3D",true,false):
		for index in mesh.mesh.get_surface_count():
			var material := mesh.mesh.surface_get_material(index)
			if material and material.resource_name == "wood":
				mesh.set_surface_override_material(index,CABINET_WOOD)
	replacement.name = "Model"
	return replacement


func bind_parts(key: String) -> void:
	for part: Node3D in parts:
		var geometry := []
		if part is MeshInstance3D:
			geometry.append(part.get_aabb())
		for child in part.get_children():
			Bounds._measure(child,Transform3D.IDENTITY,geometry)
		if geometry.is_empty():
			continue
		var bounds: AABB = geometry[0]
		for merged in geometry:
			bounds = bounds.merge(merged)
		var area := Area3D.new()
		area.collision_layer = 2
		area.collision_mask = 0
		area.set_meta("interaction_key",key)
		area.set_meta("cabinet_part",part)
		var shape := BoxShape3D.new()
		shape.size = bounds.size.max(Vector3.ONE*.040)
		var hit := CollisionShape3D.new()
		hit.shape = shape
		area.add_child(hit)
		part.add_child(area)
		area.position = bounds.get_center()
		hit_points[part] = prop.to_local(area.global_position)


func closest_part(at: Vector3) -> Node3D:
	var closest: Node3D
	var distance := INF
	var local := prop.to_local(at)
	for part in hit_points:
		var candidate: float = local.distance_squared_to(hit_points[part])
		if candidate < distance:
			closest = part
			distance = candidate
	return closest


func is_open(part: Node3D) -> bool:
	if part:
		return opened_parts.has(part)
	return !opened_parts.is_empty() or (is_instance_valid(open_model) and open_model.visible)


func set_part_open(part: Node3D, opened: bool) -> void:
	if opened:
		opened_parts[part] = true
	else:
		opened_parts.erase(part)
	if _part_tweens.has(part):
		_part_tweens[part].kill()
	var tween := create_tween().set_trans(Tween.TRANS_SINE)
	_part_tweens[part] = tween
	var values: Array = parts[part]
	tween.tween_property(part,values[0],values[1]+values[2] if opened else values[1],.24)


func _install_open_model(scene: PackedScene) -> void:
	open_model = scene.instantiate() as Node3D
	var closed_bounds := _bounds(closed_model)
	var open_bounds := _bounds(open_model)
	var ratio := closed_bounds.size/open_bounds.size.max(Vector3.ONE*.001)
	var scale_xz := minf(ratio.x,ratio.z)
	var factor := Vector3(ratio.x,scale_xz,ratio.z)
	var shift := closed_bounds.get_center()-open_bounds.get_center()*factor
	shift.y = closed_bounds.position.y-open_bounds.position.y*factor.y
	open_model.transform = Transform3D(Basis.from_scale(factor),shift) * open_model.transform
	prop.add_child(open_model)
	open_model.hide()


func _bounds(model: Node3D) -> AABB:
	var parts_to_measure := []
	Bounds._measure(model,Transform3D.IDENTITY,parts_to_measure)
	var merged: AABB = parts_to_measure[0]
	for part in parts_to_measure:
		merged = merged.merge(part)
	return merged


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
	if is_instance_valid(open_model):
		closed_model.visible = !opened
		open_model.visible = opened
	if parts.is_empty():
		return
	for part in parts:
		set_part_open(part,opened)
