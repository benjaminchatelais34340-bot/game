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
			var vague = sin(x * 0.17) + cos(y * 0.13) + sin((x + y) * 0.07)
			var teinte = clamp(0.5 + vague * 0.12 + randf_range(-0.12, 0.12), 0.0, 1.0)
			var c = Color(0.10, 0.28, 0.12).lerp(Color(0.24, 0.48, 0.18), teinte)
			if sin(x * 0.41) * cos(y * 0.37) > 0.72:
				c = c.darkened(0.08)
			if int(x / 8) % 2 == 0:
				c = c.lightened(0.025)
			if randf() < 0.06:
				c = c.lightened(0.05)
			img.set_pixel(x, y, c)
	var nombre_details = mini(500, int(largeur * hauteur / 14000.0))
	var fleurs = [Color(1.0, 0.88, 0.35), Color(0.95, 0.60, 0.75), Color(0.85, 0.95, 1.0)]
	for i in nombre_details:
		var dx = randi_range(0, img.get_width() - 1)
		var dy = randi_range(0, img.get_height() - 1)
		match randi() % 4:
			0:
				img.set_pixel(dx, dy, Color(0.24, 0.45, 0.18))
				if dx + 1 < img.get_width():
					img.set_pixel(dx + 1, dy, Color(0.32, 0.52, 0.22))
			1:
				img.set_pixel(dx, dy, fleurs[randi() % fleurs.size()])
				if dy > 0:
					img.set_pixel(dx, dy - 1, Color(0.16, 0.34, 0.12))
			2:
				img.set_pixel(dx, dy, Color(0.36, 0.36, 0.30))
				if dx + 1 < img.get_width() and randf() < 0.5:
					img.set_pixel(dx + 1, dy, Color(0.28, 0.29, 0.25))
			3:
				img.set_pixel(dx, dy, Color(0.20, 0.16, 0.10))
				if dx + 1 < img.get_width():
					img.set_pixel(dx + 1, dy, Color(0.27, 0.21, 0.13))
	var s = Sprite2D.new()
	s.texture = ImageTexture.create_from_image(img)
	s.centered = false
	s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	s.scale = Vector2(taille_pixel, taille_pixel)
	return s

static func dessiner_ellipse(img: Image, centre: Vector2, rayon: Vector2, couleur: Color):
	for y in range(maxi(0, int(centre.y - rayon.y)), mini(img.get_height(), int(centre.y + rayon.y) + 1)):
		for x in range(maxi(0, int(centre.x - rayon.x)), mini(img.get_width(), int(centre.x + rayon.x) + 1)):
			var d = Vector2((x + 0.5 - centre.x) / rayon.x, (y + 0.5 - centre.y) / rayon.y)
			if d.length_squared() <= 1.0:
				img.set_pixel(x, y, couleur)

static func arbre_sprite():
	var img = Image.create(64, 64, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	for y in range(35, 62):
		for x in range(28, 36):
			var c = Color(0.25, 0.14, 0.06).lerp(Color(0.48, 0.30, 0.13), randf() * 0.35)
			if x == 28 or x == 35:
				c = c.darkened(0.25)
			img.set_pixel(x, y, c)
	for i in range(4):
		img.set_pixel(27 - i, 58 + i % 2, Color(0.30, 0.18, 0.08))
		img.set_pixel(36 + i, 58 + i % 2, Color(0.30, 0.18, 0.08))
	dessiner_ellipse(img, Vector2(32, 26), Vector2(24, 21), Color(0.035, 0.12, 0.055))
	dessiner_ellipse(img, Vector2(17, 28), Vector2(14, 14), Color(0.035, 0.12, 0.055))
	dessiner_ellipse(img, Vector2(46, 27), Vector2(14, 15), Color(0.035, 0.12, 0.055))
	dessiner_ellipse(img, Vector2(25, 14), Vector2(14, 12), Color(0.035, 0.12, 0.055))
	dessiner_ellipse(img, Vector2(42, 15), Vector2(13, 12), Color(0.035, 0.12, 0.055))
	dessiner_ellipse(img, Vector2(32, 25), Vector2(20, 17), Color(0.07, 0.25, 0.10))
	dessiner_ellipse(img, Vector2(18, 27), Vector2(11, 11), Color(0.09, 0.29, 0.11))
	dessiner_ellipse(img, Vector2(45, 26), Vector2(11, 12), Color(0.08, 0.27, 0.10))
	dessiner_ellipse(img, Vector2(25, 15), Vector2(11, 9), Color(0.10, 0.31, 0.12))
	dessiner_ellipse(img, Vector2(41, 16), Vector2(10, 9), Color(0.09, 0.29, 0.11))
	for y in range(5, 45):
		for x in range(3, 61):
			var c_feuillage = img.get_pixel(x, y)
			if c_feuillage.a > 0.0 and randf() < 0.14:
				if randf() < 0.5:
					c_feuillage = c_feuillage.lightened(0.10)
				else:
					c_feuillage = c_feuillage.darkened(0.10)
				img.set_pixel(x, y, c_feuillage)
	dessiner_ellipse(img, Vector2(23, 16), Vector2(10, 7), Color(0.25, 0.48, 0.18))
	dessiner_ellipse(img, Vector2(39, 17), Vector2(8, 6), Color(0.20, 0.42, 0.16))
	dessiner_ellipse(img, Vector2(17, 24), Vector2(6, 5), Color(0.22, 0.45, 0.17))
	return sprite_de_image(img, 2.5)

static func buisson_sprite():
	var img = Image.create(40, 32, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	dessiner_ellipse(img, Vector2(10, 19), Vector2(12, 12), Color(0.035, 0.13, 0.055))
	dessiner_ellipse(img, Vector2(30, 19), Vector2(12, 12), Color(0.035, 0.13, 0.055))
	dessiner_ellipse(img, Vector2(20, 13), Vector2(14, 12), Color(0.035, 0.13, 0.055))
	dessiner_ellipse(img, Vector2(20, 21), Vector2(16, 10), Color(0.035, 0.13, 0.055))
	dessiner_ellipse(img, Vector2(11, 18), Vector2(9, 9), Color(0.08, 0.29, 0.11))
	dessiner_ellipse(img, Vector2(29, 18), Vector2(9, 9), Color(0.09, 0.31, 0.12))
	dessiner_ellipse(img, Vector2(20, 12), Vector2(11, 9), Color(0.11, 0.34, 0.13))
	dessiner_ellipse(img, Vector2(20, 20), Vector2(13, 8), Color(0.07, 0.26, 0.10))
	for y in range(3, 29):
		for x in range(2, 38):
			var c_buisson = img.get_pixel(x, y)
			if c_buisson.a > 0.0 and randf() < 0.16:
				if randf() < 0.5:
					c_buisson = c_buisson.lightened(0.12)
				else:
					c_buisson = c_buisson.darkened(0.10)
				img.set_pixel(x, y, c_buisson)
	dessiner_ellipse(img, Vector2(14, 12), Vector2(6, 4), Color(0.25, 0.48, 0.18))
	dessiner_ellipse(img, Vector2(27, 14), Vector2(5, 4), Color(0.22, 0.45, 0.17))
	var fleurs = [Color(1.0, 0.85, 0.25), Color(0.95, 0.55, 0.75), Color(0.85, 0.95, 1.0)]
	for i in 10:
		var fx = randi_range(5, 34)
		var fy = randi_range(7, 23)
		if img.get_pixel(fx, fy).a > 0.0:
			img.set_pixel(fx, fy, fleurs[randi() % fleurs.size()])
	return sprite_de_image(img, 3)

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
