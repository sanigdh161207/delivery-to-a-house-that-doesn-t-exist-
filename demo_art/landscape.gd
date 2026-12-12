extends RefCounted

# Two small original woodcut landscapes and a moonlit view for the windows.
static func create(style: int) -> Texture2D:
	var path = "res://demo_art/" + ["pines", "valley", "night"][style] + ".png"
	if ResourceLoader.exists(path):
		return load(path)
	var img = Image.create(96, 64, false, Image.FORMAT_RGB8)
	var rng = RandomNumberGenerator.new()
	rng.seed = 3340 + style
	var palette = [
		["514653","c18767","73515a","493843","362a31","231c26","f4cf8c"],
		["3c424f","ccac85","6c6464","524347","343637","251f25","ffdda3"],
		["151626","596083","31374d","22243a","171929","0a0a16","b7c0da"]
	][style].map(func(s): return Color(s))
	var sun = Vector2(60 if style != 1 else 30, 21)
	for x in 96:
		var ridge = 33 + 5*sin(0.14*x) + 4*cos(0.22*x+style) + rng.randf_range(-1,1)
		for y in 64:
			var c = palette[0].lerp(palette[1], minf(1.0,y/36.0))
			if Vector2(x,y).distance_to(sun) < 6:
				c = palette[6]
			if y > ridge:
				c = palette[2]
			if y > 40 + 4*sin(x*0.09):
				c = palette[3]
			if y > 45:
				c = palette[1].lerp(palette[3], (y-45)*0.05)
				if absf(x-sun.x) < rng.randf_range(0,9) and y%3 == 0:
					c = palette[6]
			if y > 51 + sin(0.1*x)*3 + sin(x*0.05)*4:
				c = palette[4]
			img.set_pixel(x,y,c*rng.randf_range(0.85,1.12))
	for i in 14:
		var x = [6,19,32,77,88,48,70][i%7] + rng.randi_range(-4,4)
		var base = 45 if i < 7 else 59
		var h = rng.randi_range(8,24) if i < 7 or i > 11 else rng.randi_range(28,54)
		if style == 1 and x < 50:
			h /= 3
		for j in h:
			var reach = int((j%7 + j*0.1)*minf(1,j*0.1)*h/64) if j < h-6 else 0
			for dx in range(-reach,reach+1):
				img.set_pixel(clampi(x+dx,0,95),base-h+j,palette[4 if i < 7 else 5])
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)
