class_name PixelArt
extends RefCounted

static func pixel_plein(img: Image, x: int, y: int) -> bool:
	if x < 0 or y < 0 or x >= img.get_width() or y >= img.get_height():
		return false
	return img.get_pixel(x, y).a > 0.0

static func appliquer_relief(img: Image):
	var source = img.duplicate() as Image
	for y in range(img.get_height()):
		for x in range(img.get_width()):
			var c = source.get_pixel(x, y)
			if c.a <= 0.0:
				continue
			var alpha = c.a
			var bord_haut = not pixel_plein(source, x, y - 1)
			var bord_gauche = not pixel_plein(source, x - 1, y)
			var bord_bas = not pixel_plein(source, x, y + 1)
			var bord_droite = not pixel_plein(source, x + 1, y)
			if bord_haut or bord_gauche:
				c = c.lightened(0.18)
			if bord_bas or bord_droite:
				c = c.darkened(0.18)
			img.set_pixel(x, y, Color(c.r, c.g, c.b, alpha))

static func sprite_de_image(img, taille_pixel):
	appliquer_relief(img)
	var s = Sprite2D.new()
	s.texture = ImageTexture.create_from_image(img)
	s.centered = true
	s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	s.scale = Vector2(taille_pixel, taille_pixel)

	var ombre = Sprite2D.new()
	ombre.texture = s.texture
	ombre.centered = s.centered
	ombre.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	ombre.modulate = Color(0, 0, 0, 0.25)
	ombre.position = Vector2(1, 1)
	ombre.show_behind_parent = true
	s.add_child(ombre)
	return s

static func fond_pixel(largeur, hauteur, taille_pixel):
	var img = Image.create(int(ceil(largeur / taille_pixel)), int(ceil(hauteur / taille_pixel)), false, Image.FORMAT_RGBA8)
	for y in range(img.get_height()):
		for x in range(img.get_width()):
			img.set_pixel(x, y, Color(0.06, 0.18, 0.09).lerp(Color(0.10, 0.26, 0.12), randf()))
	var s = Sprite2D.new()
	s.texture = ImageTexture.create_from_image(img)
	s.centered = false
	s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	s.scale = Vector2(taille_pixel, taille_pixel)
	return s

static func arbre_sprite():
	var img = Image.create(48, 48, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	for y in range(48):
		for x in range(48):
			var d = Vector2(x - 24, y - 22).length()
			if d < 20:
				var c = Color(0.08, 0.25, 0.10).lerp(Color(0.20, 0.45, 0.20), randf())
				if d > 16:
					c = c.darkened(0.35)
				img.set_pixel(x, y, c)
	for y in range(26, 48):
		for x in range(22, 26):
			img.set_pixel(x, y, Color(0.35, 0.22, 0.10))
	return sprite_de_image(img, 3)

static func buisson_sprite():
	var img = Image.create(24, 24, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	for y in range(24):
		for x in range(24):
			var d = Vector2(x - 12, y - 13).length()
			if d < 10:
				img.set_pixel(x, y, Color(0.08, 0.25, 0.10).lerp(Color(0.20, 0.45, 0.20), randf()))
	return sprite_de_image(img, 4)

static func objet_sprite(type, taille_pixel = 3):
	var img = Image.create(16, 16, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	match type:
		"repulsion":
			for y in range(16):
				for x in range(16):
					var d = Vector2(x - 7.5, y - 7.5).length()
					if d < 7:
						img.set_pixel(x, y, Color(1, 0.85, 0.2).lerp(Color(1, 0.95, 0.5), randf()))
		"vie":
			for y in range(16):
				for x in range(16):
					var croix = (abs(x - 7.5) < 2.5 and abs(y - 7.5) < 6.5) or (abs(y - 7.5) < 2.5 and abs(x - 7.5) < 6.5)
					if croix:
						img.set_pixel(x, y, Color(0.2, 1, 0.4).lerp(Color(0.5, 1, 0.6), randf()))
		"laser":
			for i in range(2, 14):
				for t in range(2):
					img.set_pixel(i + t, 14 - i, Color(1, 0.3, 0.3))
					img.set_pixel(i, 14 - i + t, Color(1, 0.3, 0.3))
		"attraction":
			for y in range(16):
				for x in range(16):
					var d = Vector2(x - 7.5, y - 7.5).length()
					if d > 4.5 and d < 7:
						img.set_pixel(x, y, Color(0.7, 0.4, 1).lerp(Color(0.9, 0.7, 1), randf()))
		"propulsion":
			for offset in [0, 5]:
				for y in range(16):
					for x in range(16):
						var xx = x - offset
						var d1 = abs(y - 7.5) - (xx - 2) * 0.5
						if xx > 2 and xx < 14 and abs(d1) < 2:
							img.set_pixel(x, y, Color(0.2, 0.8, 1).lerp(Color(0.5, 0.9, 1), randf()))
	return sprite_de_image(img, taille_pixel)

static func octogone(taille, coupe):
	return PackedVector2Array([
		Vector2(-taille + coupe, -taille),
		Vector2(taille - coupe, -taille),
		Vector2(taille, -taille + coupe),
		Vector2(taille, taille - coupe),
		Vector2(taille - coupe, taille),
		Vector2(-taille + coupe, taille),
		Vector2(-taille, taille - coupe),
		Vector2(-taille, -taille + coupe)
	])

static func objet_token(type):
	var token = Node2D.new()
	var couleur = Color(1, 0.85, 0.2)
	match type:
		"repulsion":
			couleur = Color(1, 0.85, 0.2)
		"vie":
			couleur = Color(0.2, 1, 0.4)
		"laser":
			couleur = Color(1, 0.3, 0.3)
		"attraction":
			couleur = Color(0.7, 0.4, 1)
		"propulsion":
			couleur = Color(0.2, 0.8, 1)
	var exterieur = Polygon2D.new()
	exterieur.polygon = octogone(26, 8)
	exterieur.color = couleur
	token.add_child(exterieur)
	var interieur = Polygon2D.new()
	interieur.polygon = octogone(21, 7)
	interieur.color = Color(0.08, 0.08, 0.10, 0.95)
	token.add_child(interieur)
	var icone = objet_sprite(type, 2)
	token.add_child(icone)
	return token

static func nuage_pixel(couleur, alpha_nuage = 0.6):
	var w = 32
	var h = 16
	var img = Image.create(w, h, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var blobs = []
	for i in range(5):
		blobs.append({
			"x": randf_range(0.2, 0.8) * w,
			"y": randf_range(0.35, 0.65) * h,
			"r": randf_range(0.2, 0.4) * w
		})
	for y in range(h):
		for x in range(w):
			var densite = 0.0
			for b in blobs:
				var d = Vector2(x - b.x, y - b.y).length() / b.r
				densite = max(densite, 1.0 - d)
			if densite > 0.25:
				img.set_pixel(x, y, Color(couleur.r, couleur.g, couleur.b, alpha_nuage))
	var s = Sprite2D.new()
	s.texture = ImageTexture.create_from_image(img)
	s.centered = true
	s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	return s
