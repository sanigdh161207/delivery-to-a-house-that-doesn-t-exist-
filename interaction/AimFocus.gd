extends RefCounted

var meshes := {}
var focused := ""
var white := ShaderMaterial.new()
var blue := ShaderMaterial.new()

func _init():
	for mat in [white,blue]:
		mat.shader = preload("res://interaction/outline.gdshader")
	blue.set_shader_parameter("ink",Color.DEEP_SKY_BLUE)

func reset():
	select("")
	meshes.clear()

func register(key, model, collider):
	var parts = model.find_children("*","GeometryInstance3D",true,false)
	if model is GeometryInstance3D:
		parts.append(model)
	meshes[key] = parts
	collider.set_meta("interaction_key",key)

func area(key,model,center,size):
	var body = Area3D.new()
	body.collision_layer = 2
	body.collision_mask = 0
	var col = CollisionShape3D.new()
	col.shape = BoxShape3D.new()
	col.shape.size = size
	body.add_child(col)
	model.add_child(body)
	body.global_transform = Transform3D(Basis.IDENTITY,center)
	register(key,model,body)

func select(key: String):
	if focused == key:
		return
	for mesh in meshes.get(focused,[]):
		mesh.material_overlay = null
	focused = key
	for mesh in meshes.get(key,[]):
		mesh.material_overlay = blue if key in ["a","b"] else white

func update(camera,player,stage,dark):
	var key = ""
	if !dark:
		var eye = camera.global_position
		var query = PhysicsRayQueryParameters3D.create(eye,eye-camera.global_basis.z*2.5,3,[player.get_rid()])
		query.collide_with_areas = true
		var hit = camera.get_world_3d().direct_space_state.intersect_ray(query)
		if !hit.is_empty():
			key = hit.collider.get_meta("interaction_key","")
		if key != [".","C","T","B","E"][stage] and !(stage==4 and key in ["a","b"]):
			key = ""
	select(key)
	return key
