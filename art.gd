extends RefCounted

# Pixel silhouettes drawn at native texel resolution.
static func apparition(face = false):
	var img = Image.create(48, 96, false, Image.FORMAT_RGBA8)
	for y in 96:
		for x in 48:
			var u = x - 24
			var a = abs(u)
			var c = ""
			var fold = sin(u * 1.55 + sin(y * 0.12) + u * (96-y) * 0.016)
			if y >= 20 and a < 10 + (y-20)*0.105 and y < 92 + 3*fold:
				c = "665869" if fold < -0.4 else ("c5ac99" if fold > 0.65 else "99838a")
				if y > 76 + 6*fold:
					c = "443342"
			if y >= 18 and y < 63 + u*0.22 and a >= 11 and a < 15 + y*0.09:
				c = "a58c80" if y > 38 else "d7cbb3"
				if y > 53 and x%2 == 0:
					c = ""
			var lock = sin(x*13.1)*5 + sin(x*3.7)*3
			if y >= 2 + u*u*0.105 and a < 10 + y*0.095 and y < 46 + lock - a*0.6:
				c = "100e18" if fold < 0.65 else "302334"
			if face and y > 8 and y < 31 and a < 10 - max(0,y-21)*0.68:
				c = "d3c6a3" if a < 7 else "94706a"
				if (y in range(13,18) and abs(a-5)<3) or (y > 19 and a < 3 + sin(y)):
					c = "180c19"
				if y == 15 and a == 5:
					c = "ff562d"
			if c != "":
				img.set_pixel(x,y,Color(c))
	return ImageTexture.create_from_image(img)

static func torch(parent):
	var img = Image.create(76,60,false,Image.FORMAT_RGBA8)
	for y in 60:
		for x in 76:
			var c = ""
			var t = (x+y)*0.5
			var u = x-y-5
			var r = Vector2(x-16,y-12).length()
			if y > 29 and u > -12 and u < 14:
				c = "633f40" if u < 6 else "a76a51"
				if t > 43:
					c = "352939" if u < 7 else "594052"
					if t < 47:
						c = "96604b"
			if t > 12 and t < 39 and abs(u)<10:
				c = "25212e" if u < 3 else "4e4852"
				if int(t)%4 == 0:
					c = "161522"
			if r < 12:
				c = "ffdc91" if r > 10 else ("514453" if r > 8 else "24202b")
			if t > 24 and t < 40 and u < 0 and u > -13:
				c = "c18360" if int(t)%4 else "6a3935"
			if abs(u-6)<4 and t > 24 and t < 35:
				c = "e4a474" if t < 28 else "ae644a"
			if c != "":
				img.set_pixel(x,y,Color(c))
	parent.polygon = PackedVector2Array()
	var sprite = Sprite2D.new()
	sprite.texture = ImageTexture.create_from_image(img)
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.scale = Vector2(2,2)
	sprite.position = Vector2(549,300)
	parent.add_child(sprite)
