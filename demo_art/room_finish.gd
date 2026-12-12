extends RefCounted
## LightsOut demo material pass. No input, timers, AI, gameplay state or collisions.
## Create one instance per house. Call apply_to(world) after the room builder finishes.
var textures := {}
var paints := {}
var grain := FastNoiseLite.new()

const SIZES = {
	"wall": Vector2i(48, 144),
	"plaster": Vector2i(64, 64),
	"floor": Vector2i(96, 96),
	"panel": Vector2i(64, 56),
	"door": Vector2i(64, 160),
	"runner": Vector2i(128, 160),
	"velvet": Vector2i(48, 48),
	"oak": Vector2i(64, 64)
}


func _init():
	grain.seed = 2941
	grain.frequency = 0.09
	grain.fractal_octaves = 3


func _paint(kind: String, tint: Color, repeat: Vector2) -> StandardMaterial3D:
	var key = kind + tint.to_html() + str(repeat)
	if paints.has(key):
		return paints[key]
	var mat = StandardMaterial3D.new()
	if not textures.has(kind):
		var file = "res://demo_art/" + kind + ".png"
		if kind == "floor":
			file = "res://assets/environment/07 Surface textures/Worn pine floor.png"
		elif kind == "oak":
			file = "res://assets/environment/07 Surface textures/Peeling wood.png"
		if ResourceLoader.exists(file):
			textures[kind] = load(file)
		else:
			textures[kind] = _tile(kind)
	mat.albedo_texture = textures[kind]
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
	mat.texture_repeat = true
	mat.albedo_color = tint
	# BoxMesh unwraps six faces on a 3 by 2 sheet. Repeat once per face.
	mat.uv1_scale = Vector3(3.0 * repeat.x, 2.0 * repeat.y, 1)
	mat.roughness = 0.97
	paints[key] = mat
	return mat


func apply_to(world: Node3D) -> int:
	var count = 0
	for m in world.get_children():
		if not m is MeshInstance3D or not m.mesh is BoxMesh:
			continue
		if m.has_meta("lo_finish"):
			continue
		var src = m.material_override
		if not src is StandardMaterial3D or src.albedo_texture != null:
			continue
		var code = src.albedo_color.to_html(false)
		var s: Vector3 = m.mesh.size
		var kind = ""
		var tint = Color.WHITE
		var rep = Vector2.ONE
		match code:
			"97735a", "617670", "775569", "677489", "493333":
				if s.y < 2.8:
					continue
				kind = "wall"
				tint = (
					{
						"617670": Color("b7e5db"),
						"775569": Color("e8b9c9"),
						"677489": Color("bcd6f7")
					}
					. get(code, Color.WHITE)
				)
				rep.x = maxf(s.x, s.z)
			"543729":
				kind = "floor"
				rep = Vector2(s.x / 2, s.z / 2)
			"493e40":
				kind = "plaster"
				rep = Vector2(s.x / 2, s.z / 2)
			"352222":
				kind = "panel"
			"482922":
				kind = "door"
			"853e32", "42515b", "66334a", "394746":
				if s.y > 0.05:
					continue
				kind = "runner"
				tint = (
					{
						"42515b": Color("99e2fb"),
						"66334a": Color("ecabca"),
						"394746": Color("90d7b7")
					}
					. get(code, Color.WHITE)
				)
			"65422d":
				kind = "oak"
			"a04531", "802e27", "d15a3b", "91332b":
				kind = "velvet"
				tint = Color("ffe1cb") if code == "d15a3b" else Color("d6ad9b")
			_:
				continue
		m.set_meta("lo_finish", src)
		m.material_override = _paint(kind, tint, rep)
		count += 1
	return count


func restore(world: Node3D):
	for m in world.get_children():
		if m.has_meta("lo_finish"):
			m.material_override = m.get_meta("lo_finish")
			m.remove_meta("lo_finish")


# All motifs are drawn on the material's native pixel grid, once per style.
func _tile(kind: String) -> Texture2D:
	var size: Vector2i = SIZES[kind]
	var img = Image.create(size.x, size.y, false, Image.FORMAT_RGB8)
	var rng = RandomNumberGenerator.new()
	rng.seed = kind.hash()
	for y in size.y:
		for x in size.x:
			var patch = grain.get_noise_2d(x, y)
			var a = 1.0 + patch * 0.23 + rng.randf_range(-0.065, 0.065)
			var c = Color("807168")
			match kind:
				"wall":
					c = Color("978574")
					var u = absi(x % 16 - 8)
					var v = absi((y + ((x / 16 as int) % 2) * 8) % 16 - 8)
					if u + v == 7 or (u == 0 and v <= 3) or (u == 2 and v == 1):
						a *= 0.91
					if u + v <= 1:
						a *= 0.85
					a *= 0.64 + 0.36 * clampf(minf(y, absf(y - 102)) / 13, 0, 1)
					if y > 100:
						c = Color("574438")
					if y < 3:
						c = Color("392d2b")
					if y == 3:
						c = Color("645040")
					if patch > 0.32:
						a *= 0.82
				"plaster":
					c = Color("564d4c")
					a += 0.12 * patch
				"floor":
					var plank = x / 12 as int
					var along = (y + plank * 31) % 96
					c = Color("76513e")
					a += grain.get_noise_2d(x * 4, y * 0.35) * 0.33 + 0.09 * sin(plank * 29.0)
					if x % 12 == 0 or along == 0:
						a *= 0.38
					elif x % 12 == 1:
						a *= 1.18
					if (x % 12 == 2 or x % 12 == 10) and (along == 2 or along == 94):
						a *= 0.48
				"oak", "door", "panel":
					c = Color("694635") if kind != "panel" else Color("53382e")
					a += grain.get_noise_2d(x * 6, y * 0.32) * 0.38
					if kind == "panel":
						if y < 6 or y >= 51:
							a *= 0.6
						if y in [1, 5, 50]:
							a *= 1.6
						if x % 16 == 0:
							a *= 0.47
						if x % 16 == 1:
							a *= 1.25
					if kind == "door":
						var edge = mini(x, 63 - x)
						if edge < 4 or y < 7 or y > 153:
							a *= 0.42
						if edge == 4 or y == 7:
							a *= 1.28
						if y > 12 and y < 148:
							var d = mini(
								mini(edge - 8, 27 - edge), mini((y - 13) % 69, 63 - (y - 13) % 69)
							)
							if d == 0 or d == 2:
								a *= 0.52
							if d == 1:
								a *= 1.22
							if d > 2:
								a *= 0.81
				"runner":
					var u = mini(x, 127 - x)
					var v = mini(y, 159 - y)
					var edge = mini(u, v)
					c = Color("773337")
					if edge < 2 or edge in [5, 12, 15]:
						c = Color("382634")
					if edge in [2, 4, 13, 16]:
						c = Color("c38f5a")
					if edge > 5 and edge < 12:
						var k = absi((u if v < u else v) % 10 - 5) + absi(edge - 9)
						c = Color("b58254") if k < 3 else Color("57303a")
					if edge > 16:
						var d = absi(63 - u) + roundi((79 - v) * 0.75)
						if d < 39:
							c = Color("512936")
						if d in [38, 41, 24, 16, 5] or d < 3:
							c = Color("d1a369")
						if d < 24 and d > 16:
							c = Color("a85b3e")
						if d in [28,30,35] and (u+v)%5 < 3:
							c = Color("aa7046")
						if d > 42 and absi(u % 12 - 6) + absi(v % 12 - 6) < 3:
							c = Color("a3674d")
					a *= 0.92 + 0.08 * (y % 2)
				"velvet":
					c = Color("a54d40")
					if x % 3 == 0:
						a *= 0.92
					if mini(mini(x, 47 - x), mini(y, 47 - y)) <= 1:
						a *= 0.7
			img.set_pixel(
				x, y, Color(clampf(c.r * a, 0, 1), clampf(c.g * a, 0, 1), clampf(c.b * a, 0, 1))
			)
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)
