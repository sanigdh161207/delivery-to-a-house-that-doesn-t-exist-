extends RefCounted
## Builds continuous wall faces from the collision volumes, with trims at the
## exposed edges. The collider and the room graph retain their original sizes.

const PALETTE := {
	"hall": Color("c3b098"), "dining": Color("acb39e"), "store": Color("a89b89"),
	"kitchen": Color("b4b8ab"), "entry": Color("a9a29a"), "passage": Color("b5a998"),
	"bedroom": Color("bba69d"), "bath": Color("b4bbc0"),
	"upstairs": Color("b2a490"), "basement": Color("979d9d"), "stair": Color("afa494"),
	"threshold": Color("c7b49d"),
}
const BASEBOARD := [Vector2(0,0.038),Vector2(0.118,0.038),Vector2(0.13,0.029),Vector2(0.153,0.029),Vector2(0.161,0.008),Vector2(0.164,0)]
const CROWN := [Vector2(-0.11,0),Vector2(-0.096,0.02),Vector2(-0.055,0.031),Vector2(-0.020,0.057),Vector2(0,0.057)]
const RAIL := [Vector2(0.91,0),Vector2(0.922,0.023),Vector2(0.955,0.023),Vector2(0.967,0)]

var sections: Array[AABB] = []
var styles: Array[String] = []
var builders: Dictionary = {}
var finish

func _init(visual_finish):
	finish = visual_finish

func add(bounds: AABB, style: String) -> void:
	sections.append(bounds)
	styles.append(style)

func _subtract(rect: Rect2, cover: Rect2) -> Array[Rect2]:
	var overlap := rect.intersection(cover)
	if !overlap.has_area():
		return [rect]
	var pieces: Array[Rect2] = []
	if overlap.position.x > rect.position.x:
		pieces.append(Rect2(rect.position,Vector2(overlap.position.x-rect.position.x,rect.size.y)))
	if overlap.end.x < rect.end.x:
		pieces.append(Rect2(Vector2(overlap.end.x,rect.position.y),Vector2(rect.end.x-overlap.end.x,rect.size.y)))
	if overlap.position.y > rect.position.y:
		pieces.append(Rect2(Vector2(overlap.position.x,rect.position.y),Vector2(overlap.size.x,overlap.position.y-rect.position.y)))
	if overlap.end.y < rect.end.y:
		pieces.append(Rect2(Vector2(overlap.position.x,overlap.end.y),Vector2(overlap.size.x,rect.end.y-overlap.end.y)))
	return pieces

func _exposed(index: int, axis: int, side: float) -> Array[Rect2]:
	var wall := sections[index]
	var along := Vector3.AXIS_Z if axis == Vector3.AXIS_X else Vector3.AXIS_X
	var plane := wall.end[axis] if side > 0 else wall.position[axis]
	var outside := plane + side * 0.0005
	var inside := plane - side * 0.0005
	var exposed: Array[Rect2] = [Rect2(Vector2(wall.position[along],wall.position.y),Vector2(wall.size[along],wall.size.y))]
	for i in sections.size():
		if i == index:
			continue
		var other := sections[i]
		var blocked := outside > other.position[axis] and outside < other.end[axis]
		# In overlaps, emit a coincident exterior face only once.
		if !blocked and i < index and inside > other.position[axis] and inside < other.end[axis]:
			blocked = is_equal_approx(other.end[axis] if side > 0 else other.position[axis],plane)
		if !blocked:
			continue
		var cover := Rect2(Vector2(other.position[along],other.position.y),Vector2(other.size[along],other.size.y))
		var remainder: Array[Rect2] = []
		for rect in exposed:
			remainder.append_array(_subtract(rect,cover))
		exposed = remainder
		if exposed.is_empty():
			break
	return exposed

func _material(key: String) -> StandardMaterial3D:
	if key == "trim":
		return finish.surface("oak",Color("c3a88f"))
	if key == "tile":
		return finish.surface("tile",Color("9baab2"))
	if key == "basement":
		return finish.surface("concrete",Color("aab0af"))
	if key.ends_with("_lower"):
		return finish.surface("plaster",PALETTE[key.trim_suffix("_lower")].darkened(0.21))
	return finish.surface("plaster",PALETTE[key])

func _quad(key: String, points: Array[Vector3], normal: Vector3) -> void:
	if !builders.has(key):
		var surface := SurfaceTool.new()
		surface.begin(Mesh.PRIMITIVE_TRIANGLES)
		surface.set_material(_material(key))
		builders[key] = surface
	var builder: SurfaceTool = builders[key]
	var order := [0,1,2,0,2,3]
	if (points[1]-points[0]).cross(points[2]-points[0]).dot(normal) > 0:
		order = [0,2,1,0,3,2]
	for index in order:
		builder.set_normal(normal)
		builder.add_vertex(points[index])

func _point(normal: Vector3, tangent: Vector3, plane: float, along: float, height: float, depth: float) -> Vector3:
	return normal * plane + tangent * along + Vector3.UP * height + normal * depth

func _strip(normal: Vector3, tangent: Vector3, plane: float, start: float, end: float, bottom: Vector2, top: Vector2, key: String) -> void:
	var slope := (top.y-bottom.y)/(top.x-bottom.x)
	var face_normal := (normal-Vector3.UP*slope).normalized()
	_quad(key,[
		_point(normal,tangent,plane,start,bottom.x,bottom.y),
		_point(normal,tangent,plane,end,bottom.x,bottom.y),
		_point(normal,tangent,plane,end,top.x,top.y),
		_point(normal,tangent,plane,start,top.x,top.y),
	],face_normal)

func _profile(profile: Array, elevation: float, normal: Vector3, tangent: Vector3, plane: float, start: float, end: float) -> void:
	var offset := Vector2(elevation,0)
	for index in range(1,profile.size()):
		_strip(normal,tangent,plane,start,end,offset+profile[index-1],offset+profile[index],"trim")
	for cap in [start,end]:
		var end_normal := -tangent if cap == start else tangent
		for index in range(1,profile.size()):
			var a: Vector2 = offset+profile[index-1]
			var b: Vector2 = offset+profile[index]
			_quad("trim",[
				_point(normal,tangent,plane,cap,a.x,0),
				_point(normal,tangent,plane,cap,a.x,a.y),
				_point(normal,tangent,plane,cap,b.x,b.y),
				_point(normal,tangent,plane,cap,b.x,0),
			],end_normal)

func _panel(rect: Rect2, key: Array) -> void:
	var normal: Vector3 = key[0]
	var tangent := Vector3.RIGHT if is_zero_approx(normal.x) else Vector3.BACK
	var plane: float = key[1]
	var style: String = key[2]
	var base: float = key[3]
	var ceiling: float = key[4]
	var low := rect.position.y
	var high := rect.end.y
	var start := rect.position.x
	var end := rect.end.x
	var border := base + (1.18 if style == "bath" else 0.944)
	if style in ["hall","dining","bedroom","bath"] and low < border and high > border:
		_strip(normal,tangent,plane,start,end,Vector2(low,0),Vector2(border,0),"tile" if style == "bath" else style+"_lower")
		_strip(normal,tangent,plane,start,end,Vector2(border,0),Vector2(high,0),style)
		_profile(RAIL,base+0.235 if style == "bath" else base,normal,tangent,plane,start,end)
	else:
		_strip(normal,tangent,plane,start,end,Vector2(low,0),Vector2(high,0),style)
	if style not in ["basement","stair"]:
		if is_equal_approx(low,base):
			_profile(BASEBOARD,base,normal,tangent,plane,start,end)
		if is_equal_approx(high,ceiling):
			_profile(CROWN,ceiling,normal,tangent,plane,start,end)

func build(parent: Node3D) -> void:
	var runs: Dictionary = {}
	for index in sections.size():
		var wall := sections[index]
		for axis in [Vector3.AXIS_X,Vector3.AXIS_Z]:
			for side in [-1.0,1.0]:
				var normal := Vector3.ZERO
				normal[axis] = side
				var plane: float = wall.end[axis] if side > 0 else -wall.position[axis]
				for rect in _exposed(index,axis,side):
					var key := [normal,plane,styles[index],wall.position.y,wall.end.y,rect.position.y,rect.size.y]
					if !runs.has(key):
						runs[key] = []
					runs[key].append(rect)
	for key in runs:
		var pieces: Array = runs[key]
		pieces.sort_custom(func(a: Rect2,b: Rect2) -> bool: return a.position.x < b.position.x)
		var run: Rect2 = pieces[0]
		for index in range(1,pieces.size()):
			var next: Rect2 = pieces[index]
			if next.position.x <= run.end.x + 0.0001:
				run = run.merge(next)
			else:
				_panel(run,key)
				run = next
		_panel(run,key)
	var mesh := ArrayMesh.new()
	for builder in builders.values():
		builder.commit(mesh)
	var shell := MeshInstance3D.new()
	shell.name = "ContinuousWalls"
	shell.mesh = mesh
	parent.add_child(shell)

func doorway(house, parent: Node3D, center: Vector3, yaw: float, ceiling: float, style: String) -> void:
	var frame := Node3D.new()
	frame.name = "DoorTrim"
	frame.position = center
	frame.rotation.y = yaw
	parent.add_child(frame,true)
	var clearance := 2.21
	add(AABB(center+Vector3(-0.5,clearance,-0.5),Vector3(1,ceiling-clearance,1)),style)
	var soffit: MeshInstance3D = house.box(frame,Vector3(0,clearance+0.012,0),Vector3(1.0,0.024,1.0),"c7b49d")
	soffit.material_override = _material(style)
	var sill: MeshInstance3D = house.box(frame,Vector3(0,-0.004,0),Vector3(1.0,0.024,1.0),"65422d")
	sill.material_override = _material("trim")
	for face in [-1.0,1.0]:
		for edge in [-1.0,1.0]:
			var architrave: MeshInstance3D = house.box(frame,Vector3(edge*0.521,clearance*0.5,face*0.516),Vector3(0.115,clearance,0.052),"65422d")
			architrave.material_override = _material("trim")
			var bead: MeshInstance3D = house.box(frame,Vector3(edge*0.486,clearance*0.5,face*0.547),Vector3(0.025,clearance,0.027),"65422d")
			bead.material_override = _material("trim")
		var head: MeshInstance3D = house.box(frame,Vector3(0,clearance+0.052,face*0.516),Vector3(1.157,0.104,0.052),"65422d")
		head.material_override = _material("trim")
