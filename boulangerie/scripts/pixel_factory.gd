class_name PixelFactory
extends RefCounted

static var cache := {}

static func tex(nom: String, taille: int, painter: Callable) -> ImageTexture:
	return tex_wh(nom, taille, taille, painter)

static func tex_wh(nom: String, w: int, h: int, painter: Callable) -> ImageTexture:
	if cache.has(nom):
		return cache[nom]
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	painter.call(img)
	var t := ImageTexture.create_from_image(img)
	cache[nom] = t
	return t

static func bruit(x: int, y: int) -> float:
	return fposmod(sin(x * 12.9898 + y * 78.233) * 43758.5453, 1.0)

static func herbe() -> ImageTexture:
	return tex("herbe", 16, func(img):
		for y in 16:
			for x in 16:
				var n = bruit(x, y)
				var c = Color(0.36, 0.56, 0.26)
				if n > 0.82:
					c = Color(0.30, 0.49, 0.22)
				elif n < 0.18:
					c = Color(0.42, 0.62, 0.30)
				img.set_pixel(x, y, c))

static func chemin() -> ImageTexture:
	return tex("chemin", 16, func(img):
		for y in 16:
			for x in 16:
				var n = bruit(x + 40, y + 9)
				var c = Color(0.72, 0.62, 0.45)
				if n > 0.85:
					c = Color(0.64, 0.54, 0.38)
				elif n < 0.15:
					c = Color(0.78, 0.69, 0.52)
				img.set_pixel(x, y, c))

static func plancher() -> ImageTexture:
	return tex("plancher", 16, func(img):
		for y in 16:
			for x in 16:
				var c = Color(0.62, 0.45, 0.28)
				if y % 4 == 3:
					c = Color(0.50, 0.36, 0.22)
				if (y / 4) % 2 == 0 and x == 7:
					c = Color(0.50, 0.36, 0.22)
				if y % 4 == 2:
					c = c.lightened(0.06)
				img.set_pixel(x, y, c))

static func mur() -> ImageTexture:
	return tex("mur", 16, func(img):
		for y in 16:
			for x in 16:
				var c = Color(0.85, 0.78, 0.62)
				if y == 15 or (y % 8 == 7 and (x + y) % 8 < 2):
					c = Color(0.70, 0.62, 0.48)
				img.set_pixel(x, y, c))

static func comptoir() -> ImageTexture:
	return tex("comptoir", 16, func(img):
		for y in 16:
			for x in 16:
				var c = Color(0.55, 0.38, 0.20)
				if y < 5:
					c = Color(0.78, 0.58, 0.33)
				if y == 5:
					c = Color(0.40, 0.27, 0.14)
				img.set_pixel(x, y, c))

static func porte() -> ImageTexture:
	return tex_wh("porte", 16, 24, func(img):
		for y in 24:
			for x in 16:
				var c = Color(0.45, 0.30, 0.15)
				if x == 0 or x == 15 or y == 0:
					c = Color(0.30, 0.19, 0.09)
				if x > 2 and x < 13 and y > 2 and y < 21:
					c = Color(0.55, 0.38, 0.19)
				if x == 11 and y > 11 and y < 14:
					c = Color(0.95, 0.80, 0.30)
				img.set_pixel(x, y, c))

static func pain() -> ImageTexture:
	return tex_wh("pain", 16, 12, func(img):
		for y in 12:
			for x in 16:
				var dx = (x - 7.5) / 7.5
				var dy = (y - 5.5) / 5.5
				if dx * dx + dy * dy <= 1.0:
					var c = Color(0.85, 0.60, 0.25)
					if dy < -0.3:
						c = Color(0.93, 0.70, 0.35)
					if abs(x - 5) < 1 or abs(x - 9) < 1:
						if y > 2 and y < 9:
							c = Color(0.65, 0.42, 0.15)
					img.set_pixel(x, y, c))

static func piece() -> ImageTexture:
	return tex("piece", 12, func(img):
		for y in 12:
			for x in 12:
				var dx = (x - 5.5) / 5.5
				var dy = (y - 5.5) / 5.5
				var d = dx * dx + dy * dy
				if d <= 1.0:
					var c = Color(0.95, 0.80, 0.25)
					if d > 0.72 or x == 5 or x == 6:
						c = Color(0.75, 0.58, 0.12)
					img.set_pixel(x, y, c))

static func four(actif: bool) -> ImageTexture:
	var nom = "four_on" if actif else "four_off"
	return tex(nom, 32, func(img):
		for y in 32:
			for x in 32:
				var c = Color(0.28, 0.28, 0.32)
				if x == 0 or y == 0 or x == 31 or y == 31:
					c = Color(0.16, 0.16, 0.19)
				if x >= 6 and x <= 25 and y >= 13 and y <= 28:
					c = Color(0.05, 0.05, 0.06)
					if actif:
						var n = bruit(x * 3, y * 5)
						if n > 0.45:
							c = Color(1.0, 0.55 + 0.3 * n, 0.10)
						elif n > 0.2:
							c = Color(0.95, 0.30, 0.05)
				img.set_pixel(x, y, c))

static func petrin() -> ImageTexture:
	return tex("petrin", 32, func(img):
		for y in 32:
			for x in 32:
				var c = Color(0.35, 0.36, 0.40)
				if x == 0 or y == 31 or x == 31:
					c = Color(0.20, 0.21, 0.24)
				var dx = (x - 15.5) / 12.0
				var dy = (y - 14.0) / 9.0
				if dx * dx + dy * dy <= 1.0 and y < 24:
					c = Color(0.78, 0.80, 0.84)
					if dx * dx + dy * dy > 0.6:
						c = Color(0.55, 0.57, 0.62)
				if y >= 24 and y <= 26 and x >= 10 and x <= 21:
					c = Color(0.85, 0.70, 0.45)
				img.set_pixel(x, y, c))

static func etagere() -> ImageTexture:
	return tex("etagere", 48, 24, func(img):
		for y in 24:
			for x in 48:
				var c = Color(0.50, 0.35, 0.18)
				if y < 3 or y > 20:
					c = Color(0.62, 0.45, 0.25)
				if y >= 4 and y <= 9 and x >= 4 and x <= 15:
					c = Color(0.85, 0.60, 0.25)
				if y >= 12 and y <= 17 and x >= 22 and x <= 33:
					c = Color(0.85, 0.60, 0.25)
				img.set_pixel(x, y, c))

static func perso(nom: String, haut: Color, peau: Color) -> ImageTexture:
	return tex_wh(nom, 12, 16, func(img):
		for y in 16:
			for x in 12:
				var c = Color(0, 0, 0, 0)
				if y < 5 and x > 1 and x < 10:
					c = peau
					if y == 0:
						c = Color(0.25, 0.18, 0.10)
					if y == 3 and (x == 3 or x == 8):
						c = Color(0.10, 0.10, 0.12)
				elif y >= 5 and y < 12 and x >= 2 and x <= 9:
					c = haut
					if x == 2 or x == 9:
						c = haut.darkened(0.25)
				elif y >= 12 and x >= 3 and x <= 8:
					c = Color(0.20, 0.20, 0.26)
				if c.a > 0.0:
					img.set_pixel(x, y, c))

static func maison(nom: String, toit: Color, mur_c: Color) -> ImageTexture:
	return tex_wh(nom, 64, 56, func(img):
		for y in 56:
			for x in 64:
				var c = Color(0, 0, 0, 0)
				if y < 22 and abs(x - 31.5) < (22 - y) * 1.6:
					c = toit
					if (x + y) % 6 == 0:
						c = toit.darkened(0.2)
				elif y >= 22 and x > 3 and x < 60 and y < 55:
					c = mur_c
					if x == 4 or x == 59 or y == 54:
						c = mur_c.darkened(0.25)
					if x > 10 and x < 20 and y > 30 and y < 42:
						c = Color(0.35, 0.55, 0.70)
					if x == 14 and (y > 30 and y < 42):
						c = mur_c.darkened(0.2)
					if x > 42 and x < 54 and y > 30 and y < 42:
						c = Color(0.35, 0.55, 0.70)
					if x > 28 and x < 38 and y > 34 and y < 55:
						c = Color(0.45, 0.30, 0.15)
						if x == 34 and y > 44:
							c = Color(0.95, 0.80, 0.30)
				if c.a > 0.0:
					img.set_pixel(x, y, c))

static func boulangerie() -> ImageTexture:
	return tex_wh("boulangerie", 96, 76, func(img):
		for y in 76:
			for x in 96:
				var c = Color(0, 0, 0, 0)
				if y < 24 and abs(x - 47.5) < (24 - y) * 2.1:
					c = Color(0.55, 0.30, 0.16)
					if (x + y) % 7 == 0:
						c = c.darkened(0.2)
				elif y >= 24 and y < 75 and x > 2 and x < 93:
					c = Color(0.90, 0.80, 0.60)
					if x == 3 or x == 92 or y == 74:
						c = c.darkened(0.25)
					if y >= 26 and y <= 36:
						if (x / 8) % 2 == 0:
							c = Color(0.80, 0.20, 0.15)
						else:
							c = Color(0.95, 0.92, 0.85)
					if x > 36 and x < 60 and y > 26 and y < 38:
						c = Color(0.85, 0.60, 0.25)
					if x > 12 and x < 26 and y > 44 and y < 60:
						c = Color(0.35, 0.55, 0.70)
					if x > 70 and x < 84 and y > 44 and y < 60:
						c = Color(0.35, 0.55, 0.70)
					if x > 41 and x < 55 and y > 46 and y < 75:
						c = Color(0.45, 0.30, 0.15)
						if x == 51 and y > 60:
							c = Color(0.95, 0.80, 0.30)
				if c.a > 0.0:
					img.set_pixel(x, y, c))
