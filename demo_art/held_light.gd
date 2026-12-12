extends RefCounted

# Optional skin on the existing HUD sprite. Local coordinates are 2x screen pixels.
var img = Image.create(100,70,false,Image.FORMAT_RGBA8)

func poly(hex, xy):
	var edge = PackedVector2Array()
	for i in range(0,xy.size(),2):
		edge.append(Vector2(xy[i],xy[i+1]))
	for y in 70:
		for x in 100:
			if Geometry2D.is_point_in_polygon(Vector2(x,y),edge):
				img.set_pixel(x,y,Color(hex))

func apply(sprite):
	if ResourceLoader.exists("res://demo_art/hand.png"):
		sprite.texture = load("res://demo_art/hand.png")
	else:
		draw()
		sprite.texture = ImageTexture.create_from_image(img)
	sprite.scale = Vector2(200,140) / Vector2(sprite.texture.get_size())
	sprite.position = Vector2(498,290)

func draw():
	# Fingers curl around the far side of the barrel.
	for i in 3:
		var p = Vector2(27 + i*4,45 + i*5)
		for y in 12:
			for x in 11:
				if Vector2(x-5,(y-5)*0.87).length() < 4.9:
					img.set_pixelv(Vector2i(p)+Vector2i(x,y),Color(["a56854","7e483a","593131","311c25"][clampi(int((x+y)/4.0),0,3)]))
	for y in 70:
		for x in 100:
			var axis = Vector2(0.74,0.673)
			var p = Vector2(x-18,y-26)
			var u = p.dot(axis)
			var v = p.dot(Vector2(-axis.y,axis.x))
			var c = ""
			var width = absf(v)
			if u >= 9 and u < 56 and width < 8.6:
				c = "17131b" if v < 5 else "0c0a12"
				if v < -4:
					c = "302832"
				if int(u)%4 == 0:
					c = "0e0b11"
			var rim = sqrt(maxf(0,163.0-v*v))*0.42
			if width <= 12.7 and u >= -rim and u < 12+rim:
				c = ["514042","382d34","2c2631","221d28","17141e","0e0b14","090810"][clampi(int((v+13)/4),0,6)]
				if u < -rim+1.6:
					c = "15111b"
				elif u < -rim+2.5 and v < 2:
					c = "987160"
				elif u > rim+10 or absf(u-rim-5)<0.85:
					c = "0e0c16"
			if c != "":
				img.set_pixel(x,y,Color(c))
	poly("49282b",[31,37,37,31,50,34,57,38,70,48,57,64,51,59,45,48,38,42,34,42])
	poly("8a4c3c",[31,36,37,31,50,34,57,38,70,48,58,60,52,56,44,44,37,40,34,41])
	poly("ae6950",[32,36,38,31,51,35,58,40,48,37,42,38,37,36,34,39])
	poly("d28b69",[32,36,37,32,41,33,38,34,35,38])
	poly("65352f",[40,40,45,39,51,45,53,52,48,45])
	poly("22101c",[50,70,53,57,60,49,70,44,77,45,98,70])
	poly("57111e",[53,70,54,58,62,49,72,45,79,47,98,70])
	poly("811e26",[54,64,56,56,63,49,73,45,78,47,68,50,59,56])
	poly("390f1c",[56,70,59,61,66,55,78,51,70,56,65,63,81,61,74,64,71,70])
