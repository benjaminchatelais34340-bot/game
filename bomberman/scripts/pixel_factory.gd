extends RefCounted

static var cache := {}

static func tex(nom: String, taille: int, painter: Callable) -> ImageTexture:
	if cache.has(nom):
		return cache[nom]
	var img := Image.create(taille, taille, false, Image.FORMAT_RGBA8)
	painter.call(img)
	var t := ImageTexture.create_from_image(img)
	cache[nom] = t
	return t

static func bruit(x: int, y: int) -> float:
	return fposmod(sin(x * 12.9898 + y * 78.233) * 43758.5453, 1.0)

static func sol() -> ImageTexture:
	return tex("sol", 32, func(img):
		for y in 32:
			for x in 32:
				var c = Color(0.78, 0.74, 0.62) if (x / 16 + y / 16) % 2 == 0 else Color(0.72, 0.68, 0.56)
				if bruit(x, y) > 0.9:
					c = c.darkened(0.08)
				img.set_pixel(x, y, c))

static func mur() -> ImageTexture:
	return tex("mur", 32, func(img):
		for y in 32:
			for x in 32:
				var c = Color(0.45, 0.32, 0.22)
				if x % 8 < 2 or y % 8 < 2:
					c = Color(0.32, 0.22, 0.14)
				if y < 4:
					c = c.lightened(0.15)
				img.set_pixel(x, y, c))

static func pilier() -> ImageTexture:
	return tex("pilier", 32, func(img):
		for y in 32:
			for x in 32:
				var c = Color(0.35, 0.37, 0.42)
				if x == 0 or y == 0 or x == 31 or y == 31:
					c = Color(0.22, 0.23, 0.27)
				if (x + y) % 8 < 2:
					c = c.darkened(0.12)
				img.set_pixel(x, y, c))

static func caisse() -> ImageTexture:
	return tex("caisse", 32, func(img):
		for y in 32:
			for x in 32:
				var c = Color(0.72, 0.50, 0.22)
				if x == 0 or y == 0 or x == 31 or y == 31:
					c = Color(0.50, 0.33, 0.13)
				if x == y or x + y == 31:
					c = Color(0.55, 0.37, 0.16)
				img.set_pixel(x, y, c))

static func bombe() -> ImageTexture:
	return tex("bombe", 32, func(img):
		for y in 32:
			for x in 32:
				var dx = (x - 15.5) / 13.0
				var dy = (y - 17.0) / 13.0
				var c = Color(0, 0, 0, 0)
				if dx * dx + dy * dy <= 1.0:
					c = Color(0.12, 0.12, 0.14)
					if dx * dx + dy * dy < 0.45 and dx < 0 and dy < 0:
						c = Color(0.35, 0.35, 0.40)
				if y >= 2 and y <= 7 and x >= 13 and x <= 19:
					c = Color(0.45, 0.30, 0.15)
				if y >= 1 and y <= 4 and x >= 18 and x <= 22:
					c = Color(0.95, 0.75, 0.25)
					if y == 1 and x >= 19 and x <= 21:
						c = Color(1.0, 0.95, 0.60)
				if c.a > 0.0:
					img.set_pixel(x, y, c))

static func bombe_ennemi(danger: bool) -> ImageTexture:
	var nom = "bombe_ennemi_danger" if danger else "bombe_ennemi"
	return tex(nom, 32, func(img):
		for y in 32:
			for x in 32:
				var dx = (x - 15.5) / 13.0
				var dy = (y - 17.0) / 13.0
				var c = Color(0, 0, 0, 0)
				if dx * dx + dy * dy <= 1.0:
					c = Color(0.10, 0.10, 0.12)
					if dx * dx + dy * dy < 0.5 and dx < 0 and dy < 0:
						c = Color(0.30, 0.30, 0.35)
				if y >= 2 and y <= 6 and x >= 14 and x <= 18:
					c = Color(0.50, 0.35, 0.18)
				if y <= 3 and x >= 18 and x <= 23:
					if danger:
						c = Color(1.0, 0.30, 0.10)
					else:
						c = Color(0.95, 0.75, 0.25)
				if y == 2 and x == 4 and dy * dy + ((x - 4) / 4.0) ** 2 < 1.0:
					c = Color(0.95, 0.95, 0.95)
				if y == 5 and x == 27:
					c = Color(0.95, 0.95, 0.95)
				if c.a > 0.0:
					img.set_pixel(x, y, c))

static func joueur() -> ImageTexture:
	return tex("joueur", 32, func(img):
		for y in 32:
			for x in 32:
				var c = Color(0, 0, 0, 0)
				if y >= 4 and y <= 13 and x >= 9 and x <= 22:
					c = Color(0.95, 0.85, 0.60)
					if y == 4:
						c = Color(0.90, 0.30, 0.20)
					if y >= 7 and y <= 9 and (x == 12 or x == 19):
						c = Color(0.10, 0.10, 0.12)
				elif y >= 14 and y <= 26 and x >= 7 and x <= 24:
					c = Color(0.90, 0.30, 0.20)
					if x == 7 or x == 24:
						c = Color(0.70, 0.20, 0.12)
				elif y >= 27 and y <= 31 and x >= 9 and x <= 14:
					c = Color(0.15, 0.15, 0.18)
				elif y >= 27 and y <= 31 and x >= 17 and x <= 22:
					c = Color(0.15, 0.15, 0.18)
				if c.a > 0.0:
					img.set_pixel(x, y, c))

static func explosion() -> ImageTexture:
	return tex("explosion", 32, func(img):
		for y in 32:
			for x in 32:
				var n = bruit(x * 2, y * 2)
				var c = Color(1.0, 0.75 + 0.2 * n, 0.15, 0.9)
				if n > 0.75:
					c = Color(1.0, 0.95, 0.55, 0.95)
				elif n < 0.3:
					c = Color(0.95, 0.40, 0.05, 0.85)
				img.set_pixel(x, y, c))

static func bonus(nom: String, couleur: Color, lettre: String) -> ImageTexture:
	return tex(nom, 32, func(img):
		for y in 32:
			for x in 32:
				var dx = (x - 15.5) / 13.0
				var dy = (y - 15.5) / 13.0
				var c = Color(0, 0, 0, 0)
				if dx * dx + dy * dy <= 1.0:
					c = couleur
					if dx * dx + dy * dy > 0.7:
						c = couleur.darkened(0.3)
				if c.a > 0.0:
					img.set_pixel(x, y, c))

static func coeur() -> ImageTexture:
	return tex("coeur", 24, func(img):
		for y in 24:
			for x in 24:
				var c = Color(0, 0, 0, 0)
				var dx = (x - 11.5) / 10.0
				var dy = (y - 9.0) / 9.0
				if dx * dx + (dy + 0.25) * (dy + 0.25) * 1.6 <= 1.0 and y > 6:
					c = Color(0.95, 0.20, 0.25)
				if y <= 8 and (abs(x - 5) < 4 or abs(x - 17) < 4) and y > 2:
					c = Color(0.95, 0.20, 0.25)
				if c.a > 0.0 and dx * dx + dy * dy < 1.4:
					img.set_pixel(x, y, c))
