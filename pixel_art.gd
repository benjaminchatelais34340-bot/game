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

static func palette_theme(theme: int) -> Dictionary:
	var palettes = [
		{
			"sol": [Color(0.20, 0.43, 0.22), Color(0.35, 0.62, 0.28), Color(0.15, 0.32, 0.20)],
			"feuillage": [Color(0.06, 0.20, 0.15), Color(0.16, 0.45, 0.25), Color(0.35, 0.68, 0.32), Color(0.62, 0.82, 0.38)],
			"tronc": Color(0.35, 0.22, 0.14),
			"detail": Color(1.0, 0.84, 0.32)
		},
		{
			"sol": [Color(0.20, 0.32, 0.32), Color(0.31, 0.47, 0.40), Color(0.14, 0.25, 0.29)],
			"feuillage": [Color(0.10, 0.20, 0.23), Color(0.25, 0.43, 0.39), Color(0.46, 0.65, 0.50), Color(0.72, 0.84, 0.62)],
			"tronc": Color(0.27, 0.28, 0.25),
			"detail": Color(0.62, 0.90, 0.72)
		},
		{
			"sol": [Color(0.43, 0.31, 0.18), Color(0.60, 0.43, 0.22), Color(0.32, 0.25, 0.18)],
			"feuillage": [Color(0.28, 0.12, 0.12), Color(0.65, 0.28, 0.16), Color(0.88, 0.52, 0.20), Color(0.98, 0.78, 0.32)],
			"tronc": Color(0.34, 0.20, 0.14),
			"detail": Color(0.95, 0.42, 0.20)
		},
		{
			"sol": [Color(0.28, 0.31, 0.27), Color(0.39, 0.42, 0.34), Color(0.20, 0.24, 0.23)],
			"feuillage": [Color(0.12, 0.18, 0.16), Color(0.27, 0.36, 0.27), Color(0.43, 0.49, 0.34), Color(0.62, 0.62, 0.43)],
			"tronc": Color(0.27, 0.23, 0.20),
			"detail": Color(0.65, 0.67, 0.55)
		},
		{
			"sol": [Color(0.15, 0.25, 0.29), Color(0.23, 0.38, 0.36), Color(0.10, 0.18, 0.25)],
			"feuillage": [Color(0.10, 0.16, 0.25), Color(0.20, 0.38, 0.39), Color(0.32, 0.62, 0.51), Color(0.55, 0.90, 0.65)],
			"tronc": Color(0.25, 0.20, 0.30),
			"detail": Color(0.45, 0.95, 0.72)
		}
	]
	return palettes[theme % palettes.size()]

static func fond_pixel(largeur, hauteur, taille_pixel, theme = 0):
	var img = Image.create(int(ceil(largeur / taille_pixel)), int(ceil(hauteur / taille_pixel)), false, Image.FORMAT_RGBA8)
	var palette = palette_theme(theme)
	var sols = palette["sol"]
	for y in range(img.get_height()):
		for x in range(img.get_width()):
			var vague = sin(x * 0.17) + cos(y * 0.13) + sin((x + y) * 0.07)
			var teinte = clamp(0.5 + vague * 0.05 + randf_range(-0.04, 0.04), 0.0, 1.0)
			var c = sols[0].lerp(sols[1], teinte)
			if sin(x * 0.41) * cos(y * 0.37) > 0.90 or (int(x / 8) + int(y / 8)) % 17 == 0:
				c = sols[2]
			if int(x / 4) % 2 == 0:
				c = c.lightened(0.015)
			c = c.lerp(Color(0.24, 0.30, 0.27), 0.22)
			img.set_pixel(x, y, c)
	var nombre_details = mini(220, int(largeur * hauteur / 24000.0))
	for i in nombre_details:
		var dx = randi_range(0, img.get_width() - 1)
		var dy = randi_range(0, img.get_height() - 1)
		match theme % 5:
			0:
				img.set_pixel(dx, dy, palette["detail"])
				if dx + 1 < img.get_width():
					img.set_pixel(dx + 1, dy, Color(0.95, 0.55, 0.65))
			1:
				img.set_pixel(dx, dy, palette["detail"])
				if randf() < 0.35 and dx + 1 < img.get_width():
					img.set_pixel(dx + 1, dy, Color(0.40, 0.65, 0.58))
			2:
				img.set_pixel(dx, dy, palette["detail"])
				if dy + 1 < img.get_height():
					img.set_pixel(dx, dy + 1, Color(0.55, 0.30, 0.16))
			3:
				img.set_pixel(dx, dy, palette["detail"])
				if dx + 1 < img.get_width():
					img.set_pixel(dx + 1, dy, Color(0.45, 0.47, 0.40))
			4:
				img.set_pixel(dx, dy, palette["detail"])
				if randf() < 0.5 and dy > 0:
					img.set_pixel(dx, dy - 1, Color(0.30, 0.65, 0.55))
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

static func arbre_sprite(theme = 0, variant = 0):
	var img = Image.create(32, 40, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var palette = palette_theme(theme)
	var feuilles = palette["feuillage"]
	var tronc = palette["tronc"]
	img.fill_rect(Rect2i(13, 23, 7, 15), Color(0.10, 0.10, 0.12))
	img.fill_rect(Rect2i(14, 24, 5, 13), tronc)
	img.fill_rect(Rect2i(15, 25, 2, 10), tronc.lightened(0.16))
	img.fill_rect(Rect2i(9, 36, 6, 3), Color(0.10, 0.10, 0.12))
	img.fill_rect(Rect2i(18, 36, 6, 3), Color(0.10, 0.10, 0.12))
	img.fill_rect(Rect2i(10, 36, 5, 2), tronc)
	img.fill_rect(Rect2i(18, 36, 5, 2), tronc)
	var variantes = [
		[
			Rect2i(10, 2, 12, 6),
			Rect2i(6, 6, 20, 8),
			Rect2i(3, 11, 26, 10),
			Rect2i(6, 19, 20, 6)
		],
		[
			Rect2i(11, 0, 10, 8),
			Rect2i(7, 6, 18, 10),
			Rect2i(5, 14, 22, 10),
			Rect2i(9, 22, 14, 5)
		],
		[
			Rect2i(6, 4, 20, 6),
			Rect2i(2, 9, 28, 9),
			Rect2i(5, 17, 22, 7),
			Rect2i(9, 22, 14, 4)
		],
		[
			Rect2i(8, 1, 16, 7),
			Rect2i(4, 7, 24, 8),
			Rect2i(1, 13, 30, 8),
			Rect2i(7, 20, 18, 5)
		]
	]
	var blocs = variantes[variant % variantes.size()]
	for bloc in blocs:
		img.fill_rect(Rect2i(bloc.position - Vector2i(1, 1), bloc.size + Vector2i(2, 2)), feuilles[0])
		img.fill_rect(bloc, feuilles[1])
		img.fill_rect(Rect2i(bloc.position + Vector2i(1, 1), Vector2i(bloc.size.x - 2, 2)), feuilles[2])
		img.fill_rect(Rect2i(bloc.position + Vector2i(1, 1), Vector2i(2, bloc.size.y - 2)), feuilles[2])
		img.fill_rect(Rect2i(bloc.position + Vector2i(1, bloc.size.y - 2), Vector2i(bloc.size.x - 2, 1)), feuilles[0])
	for i in 34:
		var x = randi_range(4, 27)
		var y = randi_range(4, 23)
		if img.get_pixel(x, y).a > 0.0:
			var couleur = feuilles[3] if randf() < 0.42 else feuilles[2]
			img.fill_rect(Rect2i(x, y, 2, 2), couleur)
	if theme % 5 == 2:
		for i in 7:
			var x = randi_range(6, 25)
			var y = randi_range(8, 21)
			if img.get_pixel(x, y).a > 0.0:
				img.fill_rect(Rect2i(x, y, 2, 2), Color(0.95, 0.30, 0.20))
	if theme % 5 == 4:
		for i in 5:
			var x = randi_range(6, 25)
			var y = randi_range(8, 22)
			if img.get_pixel(x, y).a > 0.0:
				img.set_pixel(x, y, palette["detail"])
	if variant % 4 == 3:
		for i in 8:
			var x = randi_range(5, 26)
			var y = randi_range(6, 21)
			if img.get_pixel(x, y).a > 0.0:
				img.set_pixel(x, y, palette["detail"].lerp(Color(1.0, 0.55, 0.75), 0.45))
	return sprite_de_image(img, 5.0)

static func buisson_sprite(theme = 0, variant = 0):
	var img = Image.create(24, 20, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var palette = palette_theme(theme)
	var feuilles = palette["feuillage"]
	var variantes = [
		[Rect2i(3, 7, 18, 10), Rect2i(6, 3, 12, 8), Rect2i(1, 11, 22, 6)],
		[Rect2i(5, 5, 14, 12), Rect2i(8, 1, 8, 8), Rect2i(2, 12, 20, 5)],
		[Rect2i(1, 9, 22, 8), Rect2i(4, 5, 16, 7), Rect2i(7, 3, 10, 5)],
		[Rect2i(0, 10, 24, 7), Rect2i(3, 6, 18, 8), Rect2i(6, 3, 12, 6)]
	]
	var blocs = variantes[variant % variantes.size()]
	for bloc in blocs:
		img.fill_rect(Rect2i(bloc.position - Vector2i(1, 1), bloc.size + Vector2i(2, 2)), feuilles[0])
		img.fill_rect(bloc, feuilles[1])
		img.fill_rect(Rect2i(bloc.position + Vector2i(1, 1), Vector2i(bloc.size.x - 2, 2)), feuilles[2])
	for i in 12:
		var x = randi_range(3, 20)
		var y = randi_range(5, 15)
		if img.get_pixel(x, y).a > 0.0:
			img.fill_rect(Rect2i(x, y, 2, 2), feuilles[3] if randf() < 0.45 else feuilles[2])
	for i in 5:
		var x = randi_range(4, 19)
		var y = randi_range(5, 13)
		if img.get_pixel(x, y).a > 0.0:
			img.set_pixel(x, y, palette["detail"])
	return sprite_de_image(img, 5.0)

static func decoration_sprite(kind: String, theme: int):
	var img = Image.create(16, 16, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var palette = palette_theme(theme)
	match kind:
		"fleur":
			img.fill_rect(Rect2i(7, 7, 2, 8), Color(0.16, 0.38, 0.20))
			img.fill_rect(Rect2i(5, 4, 6, 5), Color(0.20, 0.20, 0.25))
			img.fill_rect(Rect2i(6, 3, 4, 6), palette["detail"])
			img.fill_rect(Rect2i(4, 5, 8, 3), palette["detail"])
			img.fill_rect(Rect2i(7, 5, 2, 2), Color(1.0, 0.95, 0.65))
		"champignon":
			img.fill_rect(Rect2i(6, 7, 4, 7), Color(0.30, 0.25, 0.25))
			img.fill_rect(Rect2i(7, 7, 2, 6), Color(0.85, 0.78, 0.62))
			img.fill_rect(Rect2i(3, 4, 10, 5), Color(0.20, 0.16, 0.24))
			img.fill_rect(Rect2i(4, 3, 8, 5), palette["detail"])
			img.fill_rect(Rect2i(6, 4, 2, 2), Color(0.95, 0.95, 0.82))
			img.fill_rect(Rect2i(10, 6, 2, 2), Color(0.95, 0.95, 0.82))
		"pomme":
			img.fill_rect(Rect2i(4, 5, 8, 9), Color(0.20, 0.12, 0.12))
			img.fill_rect(Rect2i(5, 6, 6, 7), Color(0.90, 0.25, 0.20))
			img.fill_rect(Rect2i(6, 6, 2, 2), Color(1.0, 0.55, 0.30))
			img.fill_rect(Rect2i(8, 2, 2, 4), Color(0.30, 0.20, 0.12))
			img.fill_rect(Rect2i(9, 2, 4, 2), Color(0.25, 0.55, 0.25))
		"pierre":
			img.fill_rect(Rect2i(3, 7, 10, 7), Color(0.16, 0.18, 0.20))
			img.fill_rect(Rect2i(4, 5, 8, 8), palette["detail"])
			img.fill_rect(Rect2i(5, 5, 5, 2), palette["detail"].lightened(0.18))
			img.fill_rect(Rect2i(4, 11, 8, 2), palette["detail"].darkened(0.18))
		"cristal":
			img.fill_rect(Rect2i(7, 1, 2, 14), Color(0.12, 0.16, 0.28))
			img.fill_rect(Rect2i(4, 4, 8, 9), Color(0.12, 0.16, 0.28))
			img.fill_rect(Rect2i(6, 2, 4, 11), palette["detail"])
			img.fill_rect(Rect2i(5, 5, 6, 6), palette["detail"].lightened(0.20))
			img.fill_rect(Rect2i(7, 3, 2, 7), Color(0.85, 1.0, 0.85))
		"racine":
			img.fill_rect(Rect2i(2, 7, 12, 3), Color(0.12, 0.12, 0.18))
			img.fill_rect(Rect2i(3, 7, 10, 1), palette["tronc"])
			img.fill_rect(Rect2i(6, 3, 3, 10), palette["tronc"])
			img.fill_rect(Rect2i(9, 5, 5, 2), palette["detail"])
			img.fill_rect(Rect2i(3, 10, 4, 2), palette["detail"])
	return sprite_de_image(img, 3.0)

static func oiseau_sprite():
	var img = Image.create(32, 16, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var dark = Color(0.10, 0.16, 0.22)
	var light = Color(0.65, 0.80, 0.78)
	for frame in range(2):
		var ox = frame * 16
		img.fill_rect(Rect2i(ox + 6, 7, 6, 4), dark)
		img.fill_rect(Rect2i(ox + 10, 6, 3, 3), dark)
		img.fill_rect(Rect2i(ox + 13, 7, 2, 1), Color(0.95, 0.72, 0.25))
		if frame == 0:
			img.fill_rect(Rect2i(ox + 3, 3, 4, 4), light)
			img.fill_rect(Rect2i(ox + 5, 5, 4, 3), dark)
			img.fill_rect(Rect2i(ox + 9, 2, 4, 4), light)
			img.fill_rect(Rect2i(ox + 9, 5, 4, 3), dark)
		else:
			img.fill_rect(Rect2i(ox + 3, 10, 4, 3), light)
			img.fill_rect(Rect2i(ox + 5, 8, 4, 3), dark)
			img.fill_rect(Rect2i(ox + 9, 10, 4, 3), light)
			img.fill_rect(Rect2i(ox + 9, 8, 4, 3), dark)
	var sprite = Sprite2D.new()
	sprite.texture = ImageTexture.create_from_image(img)
	sprite.hframes = 2
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.scale = Vector2(2.0, 2.0)
	return sprite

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
