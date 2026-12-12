extends RefCounted

# Decorative geometry only. All physics and interaction positions live in house.gd.
# Local +Z points out of the wall. Batch repeated trim and furnishings by finish.
const Landscape = preload("res://demo_art/landscape.gd")
var finish
var paint = {}
var batches = {}
var origin = Transform3D.IDENTITY
var cube = BoxMesh.new()
var round_mesh = CylinderMesh.new()
var plane = PlaneMesh.new()

func _init(materials):
	finish = materials
	round_mesh.radial_segments = 12
	round_mesh.rings = 0
	round_mesh.height = 1
	plane.size = Vector2.ONE
	for item in [["oak","f3d1a8"],["walnut","a58b81"],["dark","684d50"],["crate","f5e5ce"]]:
		paint[item[0]] = finish._paint("oak",Color(item[1]),Vector2.ONE)
	paint["wine"] = finish._paint("velvet",Color("a27a8c"),Vector2.ONE)
	paint["seat"] = finish._paint("velvet",Color("ffdcc6"),Vector2.ONE)
	for i in 3:
		var mat = StandardMaterial3D.new()
		mat.albedo_texture = Landscape.create(i)
		mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
		mat.uv1_scale = Vector3(3,2,1)
		mat.roughness = 1
		if i == 2:
			mat.emission_enabled = true
			mat.emission_texture = mat.albedo_texture
			mat.emission = Color("273256")
			mat.albedo_color = Color("635575")
		paint[i] = mat
	# Soft contact pools, drawn just above the floor or the runner.
	var img = Image.create(48,48,false,Image.FORMAT_RGBA8)
	for y in 48:
		for x in 48:
			var d = Vector2(x-23.5,y-23.5).length()/24.0
			img.set_pixel(x,y,Color(0.025,0.012,0.03,0.77*(1.0-smoothstep(0.28,1,d))))
	var shadow = StandardMaterial3D.new()
	shadow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	shadow.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	shadow.albedo_texture = ImageTexture.create_from_image(img)
	paint["shadow"] = shadow

func anchor(p, yaw = 0.0):
	origin = Transform3D(Basis(Vector3.UP,yaw),p)

func put(mesh, pos, size, key, tilt = 0.0):
	if !paint.has(key):
		var mat = StandardMaterial3D.new()
		mat.albedo_color = Color(key)
		mat.roughness = 0.94
		paint[key] = mat
	var group = [mesh,paint[key]]
	if !batches.has(group):
		batches[group] = []
	var basis = Basis(Vector3.FORWARD,tilt).scaled_local(size)
	batches[group].append(origin * Transform3D(basis,pos))

func b(x,y,z,w,h,d,key,tilt = 0.0):
	put(cube,Vector3(x,y,z),Vector3(w,h,d),key,tilt)

func disc(x,y,z,diameter,height,key):
	put(round_mesh,Vector3(x,y,z),Vector3(diameter,height,diameter),key)

func pool(w,d,on_rug = false):
	put(plane, Vector3(0,0.023 if on_rug else 0.007,0), Vector3(w,1,d),"shadow")

func flush(world):
	for group in batches:
		var multi = MultiMesh.new()
		multi.transform_format = MultiMesh.TRANSFORM_3D
		multi.mesh = group[0]
		multi.instance_count = batches[group].size()
		for i in multi.instance_count:
			multi.set_instance_transform(i,batches[group][i])
		var node = MultiMeshInstance3D.new()
		node.multimesh = multi
		node.material_override = group[1]
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		world.add_child(node)
	batches.clear()

func inspect(enabled):
	for mat in paint.values():
		if mat != paint.shadow:
			mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED if enabled else BaseMaterial3D.SHADING_MODE_PER_PIXEL

func ground_spirit(spirit):
	var shadow = MeshInstance3D.new()
	shadow.mesh = plane
	shadow.position.y = 0.026
	shadow.scale = Vector3(1.04,1,0.63)
	shadow.material_override = paint.shadow
	shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	spirit.add_child(shadow)

func frame(p, yaw, w, style):
	anchor(p,yaw)
	var h = w * 0.695
	b(0,-0.03,0.013,w+0.06,h+0.06,0.024,"22191d")
	b(0,0,0.038,w,h,0.06,"walnut")
	b(0,0,0.072,w-0.095,h-0.095,0.014,"ac7847")
	b(0,0,0.08,w-0.123,h-0.123,0.014,"24181a")
	b(0,0,0.09,w-0.18,h-0.18,0.012,style)

# Keep the one-metre opening clear on both sides of each existing wall.
func casing(x,z,closed):
	anchor(Vector3(x,0,z))
	for side in [-1,1]:
		for face in [-1,1]:
			b(0.563*side,1.225,0.54*face,0.126,2.45,0.09,"walnut")
			b(0.59*side,1.225,0.59*face,0.026,2.45,0.016,"oak")
			b(0.515*side,1.225,0.59*face,0.024,2.45,0.032,"dark")
		b(0.508*side,1.21,0,0.025,2.42,1.024,"walnut")
		b(0,2.497,0.54*side,1.26,0.144,0.095,"walnut")
		b(0,2.573,0.55*side,1.34,0.033,0.13,"oak")
	b(0,2.77,0,1,0.46,1.025,"walnut")
	if z < 0 and !closed:
		b(0,2.772,0.532,0.89,0.255,0.046,"dark")
		b(0,2.772,0.556,0.849,0.217,0.018,"e6c997")
	b(0,2.432,0,1.01,0.05,1.025,"walnut")
	if !closed:
		b(0,0.009,0,1,0.018,1.04,"oak")

func bookcase(p,yaw):
	anchor(p,yaw)
	b(0,1.46,0.032,2.28,1.99,0.06,"dark")
	for side in [-1,1]:
		b(side*1.1,1.47,0.111,0.09,2.02,0.2,"oak")
	for j in 5:
		var y = 0.5+0.48*j
		b(0,y,0.135,2.29,0.059,0.216,"oak")
		if j == 4:
			break
		for i in 20:
			if (i+j*4)%17 in [5,6,7]:
				continue
			var h = 0.25+0.033*((i*3+j)%6)
			var x = (i-9.5)*0.101
			b(x,y+0.03+h/2,0.129,0.095,h,0.17,["7a322f","394b45","73462e","41313b","ab774c","293237"][(i+3*j)%6])
			b(x,y+0.09,0.217,0.085,0.016,0.009,"af8656")

func room(r,row,stage):
	var z = -row-6.5
	match r:
		0:
			frame(Vector3(7.63,1.73,-0.5), PI,1.46,0)
			frame(Vector3(2.62,1.73,-0.5), PI,1.21,1)
			frame(Vector3(0.5,1.93,-1.37),PI/2,0.95,0)
			frame(Vector3(2.03,1.72,z),0,1.16,1)
			bookcase(Vector3(9.5,0,-2.65),-PI/2)
			frame(Vector3(9.5,1.71,-5.3),-PI/2,1.06,0)
		1:
			frame(Vector3(5.1,1.76,z),0,1.97,1)
			frame(Vector3(9.5,1.72,z+4.45),-PI/2,1.35,0)
		2:
			
			frame(Vector3(0.5,1.6,z+2),PI/2,1.23,1)
			frame(Vector3(9.5,1.66,z+4.26),-PI/2,1.35,0)
		3:
			
			
			frame(Vector3(7.44,1.79,z),0,1.36,1)
			anchor(Vector3(5,0,z))
			b(0,1.62,0.025,0.72,0.29,0.046,"29191c")
			b(0,1.62,0.053,0.668,0.236,0.021,"f5cd93")
			for side in [-1,1]:
				b(0.296*side,1.62,0.067,0.026,0.026,0.01,"493129")

# Optional artist scenes use the same floor pivot as the procedural pedestals.
func prop(p,kind,world,assets):
	var model = "res://demo_art/" + {"a":"bell","b":"doll","T":"torch","B":"cell"}[kind] + ".tscn"
	if ResourceLoader.exists(model):
		var replacement = load(model).instantiate()
		world.add_child(replacement)
		replacement.position = p
		return replacement
	anchor(p)
	pool(1.06,1.06,p.x == 7)
	disc(0,0.062,0,0.416,0.12,"walnut")
	disc(0,0.342,0,0.122,0.54,"oak")
	for height in [0.16,0.54,0.62]:
		disc(0,height,0,0.196,0.052,"walnut")
	disc(0,0.66,0,0.31,0.071,"oak")
	disc(0,0.708,0,0.457,0.059,"walnut")
	if kind in ["a","b"]:
		flush(world)
	match kind:
		"T":
			return assets.place(world,"Flashlight - retro",p+Vector3.UP*0.739,Vector3.AXIS_X,0.25,32)
		"B":
			return assets.place(world,"Battery",p+Vector3.UP*0.739,Vector3.AXIS_Y,0.08)
		"a":
			disc(0,0.77,0,0.304,0.083,"c62314")
			disc(0,0.86,0,0.22,0.133,"f33917")
			disc(0,0.942,0,0.182,0.043,"eaa349")
			disc(0,1.016,0,0.064,0.128,"ab3519")
		"b":
			disc(0,0.788,0,0.24,0.117,"b51e19")
			disc(0,0.893,0,0.157,0.131,"ff371e")
			b(0,1.032,0,0.142,0.163,0.15,"e9b283")
			b(0,1.112,0,0.182,0.069,0.193,"381d1d")
			for side in [-1,1]:
				b(0.045*side,1.04,0.08,0.026,0.026,0.015,"37161c")
				b(0.118*side,0.917,0,0.061,0.17,0.081,"dc2722",-side*0.74)

	var relic = Node3D.new()
	world.add_child(relic)
	flush(relic)
	return relic

func incident(stage,seat):
	if stage < 2:
		anchor(Vector3(2.1,seat,-2.15),PI/2)
	elif stage >= 2:
		anchor(Vector3(2.78,0.09,-2.65),-0.45)
		origin = origin.rotated_local(Vector3.FORWARD,PI/2)
	disc(0,0.026,0,0.202,0.052,"b97635")
	disc(0,0.088,0,0.132,0.09,"ffcd78")
	disc(0,0.172,0,0.081,0.157,"ab652f")
	disc(0,0.253,0,0.148,0.089,"ffdc82")
	b(0,0.348,0,0.13,0.134,0.116,"e5ad54")
	for side in [-1,1]:
		b(side*0.043,0.359,0.061,0.015,0.015,0.008,"4a261a")
		b(side*0.08,0.408,0,0.052,0.101,0.057,"c88d46",side*0.37)
		b(side*0.086,0.247,0,0.06,0.147,0.048,"dba057",-side*0.47)
