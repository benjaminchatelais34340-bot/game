extends Node2D

const NB_OBSTACLES = 6
const RAYON_IMPULSION = 300.0
const POINTS_REPULSION = 10
const POINTS_LASER = 25
const POINTS_ATTRACTION = 15
const RAYON_ATTRACTION = 500.0
const VEC_NUAGE = Vector2(70, 25)
const DEMI_OUVERTURE_PONT = 60.0
const SHADER_EAU = """
shader_type canvas_item;
uniform vec4 eau_couleur : source_color = vec4(0.08, 0.24, 0.38, 1.0);
void fragment() {
    float flux = UV.y * 18.0 - TIME * 2.4;
    float vague_1 = sin(UV.x * 18.0 + flux) * 0.5 + 0.5;
    float vague_2 = sin(UV.x * 37.0 - UV.y * 24.0 + TIME * 1.7) * 0.5 + 0.5;
    float courant = smoothstep(0.72, 1.0, vague_1 * vague_2);
    float berges = smoothstep(0.0, 0.16, UV.x) * smoothstep(0.0, 0.16, 1.0 - UV.x);
    vec3 couleur = eau_couleur.rgb * (0.72 + 0.28 * berges);
    couleur += vec3(0.04, 0.12, 0.15) * courant;
    float mousse = smoothstep(0.86, 1.0, vague_1 * vague_2) * (1.0 - berges);
    couleur += vec3(0.35, 0.48, 0.50) * mousse;
    float reflet = smoothstep(0.92, 1.0, sin(UV.x * 45.0 + UV.y * 12.0 + TIME * 3.0) * 0.5 + 0.5);
    couleur += vec3(0.18, 0.25, 0.28) * reflet * berges;
    COLOR = vec4(couleur, eau_couleur.a);
}
"""

var menu_layer: CanvasLayer
var pause_layer: CanvasLayer
var menu_chien: Sprite2D
var positions_obstacles = []
var label_vies: Label
var label_niveau: Label
var label_score: Label
var zone: Rect2
var temps = 0.0
var nuages = []
var oiseaux = []
var prochain_oiseau = 5.0
var portail: Node2D
var anneau1: Line2D
var anneau2: Line2D
var rivieres_points = []
var axes_rivieres = []
var positions_ponts = []
var materiel_eau_principal: ShaderMaterial
var texture_blanc_principale: Texture2D
var transition_en_cours = false
var icone_cle: Node2D
var cle_en_animation = false

func _ready():
	add_to_group("main")
	y_sort_enabled = true
	Game.cle_trouvee = false
	Engine.time_scale = 1.0 + 0.01 * (Game.niveau - 1)
	zone = Rect2(50, 50, Game.largeur_map() - 100, Game.hauteur_map() - 100)
	var joueur = get_tree().get_first_node_in_group("joueur")
	creer_fond()
	creer_limites()
	creer_rivieres(joueur)
	creer_chemins()
	creer_nuages()
	creer_oiseaux()
	creer_mares(joueur)
	creer_obstacles(joueur)
	creer_decorations_theme()
	creer_ambience_theme()
	creer_coffre(joueur)
	creer_objet("repulsion", joueur)
	creer_objet("vie", joueur)
	creer_objet("laser", joueur)
	creer_objet("attraction", joueur)
	creer_objet("propulsion", joueur)
	if not Game.compagnon_utilise:
		creer_objet("compagnon", joueur)
	var monstres = get_tree().get_nodes_in_group("monstres")
	if not monstres.is_empty():
		var template = monstres[0].duplicate()
		for m in monstres:
			remove_child(m)
			m.queue_free()
		var nombre = Game.niveau + 2
		for i in nombre:
			apparaitre(template, joueur)
		template.free()
	creer_pieges(joueur)
	positionner_sortie()
	creer_portail()
	creer_labels()
	if Game.niveau == 1:
		afficher_menu()

func _process(delta):
	temps += delta
	deplacer_nuages(delta)
	animer_oiseaux(delta)
	animer_decorations(delta)
	animer_ambience(delta)
	animer_pieges()
	deplacer_pouvoirs(delta)
	if is_instance_valid(portail):
		if is_instance_valid(anneau1):
			anneau1.rotation = temps * 0.35
			anneau1.modulate = Color(1, 1, 1, 0.35 + 0.12 * sin(temps * 2.0))
		if is_instance_valid(anneau2):
			anneau2.rotation = -temps * 0.25
			anneau2.modulate = Color(1, 1, 1, 0.25 + 0.10 * sin(temps * 1.7 + 1.0))
		portail.scale = Vector2.ONE * (1.0 + sin(temps * 2.0) * 0.025)
		for particule in get_tree().get_nodes_in_group("portail_particules"):
			if not is_instance_valid(particule):
				continue
			var phase = float(particule.get_meta("phase", 0.0))
			var rayon: Vector2 = particule.get_meta("rayon", Vector2(60, 80))
			var vitesse = float(particule.get_meta("vitesse", 1.0))
			particule.position = Vector2(cos(temps * vitesse + phase) * rayon.x, sin(temps * vitesse + phase) * rayon.y)
			particule.modulate.a = 0.45 + 0.55 * (0.5 + 0.5 * sin(temps * 3.0 + phase))
	if is_instance_valid(label_score):
		label_score.text = "Score : " + str(Game.score)
	for detail in get_tree().get_nodes_in_group("eau_details"):
		if is_instance_valid(detail):
			var phase_eau = float(detail.get_meta("phase", 0.0))
			var alpha_eau = 0.55 + 0.35 * sin(temps * 3.0 + phase_eau)
			detail.modulate = Color(1, 1, 1, alpha_eau)
	for s in get_tree().get_nodes_in_group("objets_visuels"):
		if not is_instance_valid(s):
			continue
		var vy = float(s.get_meta("vy", 0.0))
		var y = float(s.get_meta("y", 0.0))
		var squash = float(s.get_meta("squash", 0.0))
		var phase = float(s.get_meta("phase", 0.0))
		vy += 1200.0 * delta
		y += vy * delta
		if y >= 0.0 and vy > 0.0:
			y = 0.0
			vy = -max(abs(vy) * 0.62, 350.0)
			squash = 1.0
		squash = max(squash - delta * 4.0, 0.0)
		s.set_meta("vy", vy)
		s.set_meta("y", y)
		s.set_meta("squash", squash)
		s.position.y = y
		s.rotation = sin(temps * 2.0 + phase) * 0.16
		var pulse = 1.0 + sin(temps * 4.0 + phase) * 0.05
		s.scale = Vector2((1.0 + squash * 0.4) * pulse, (1.0 - squash * 0.4) * pulse)
	for orbite in get_tree().get_nodes_in_group("pouvoirs_orbites"):
		if is_instance_valid(orbite):
			orbite.rotation = temps * 1.8 + float(orbite.get_meta("phase", 0.0))

func deplacer_pouvoirs(delta):
	for pouvoir in get_tree().get_nodes_in_group("pouvoirs_compagnon"):
		if not is_instance_valid(pouvoir):
			continue
		var direction: Vector2 = pouvoir.get_meta("direction", Vector2.RIGHT)
		var prochaine_position = pouvoir.position + direction * 35.0 * delta
		if prochaine_position.x < zone.position.x or prochaine_position.x > zone.end.x or prochaine_position.y < zone.position.y or prochaine_position.y > zone.end.y:
			direction = -direction
			prochaine_position = pouvoir.position + direction * 35.0 * delta
		pouvoir.position = prochaine_position
		var changement = float(pouvoir.get_meta("changement", 0.0)) - delta
		if changement <= 0.0:
			direction = Vector2.RIGHT.rotated(randf() * TAU)
			changement = randf_range(2.0, 4.0)
		pouvoir.set_meta("direction", direction)
		pouvoir.set_meta("changement", changement)

func theme_index() -> int:
	return (Game.niveau - 1) % 5

func creer_fond():
	var sprite = PixelArt.fond_pixel(Game.largeur_map(), Game.hauteur_map(), 8, theme_index())
	sprite.z_index = -10
	add_child(sprite)

func texture_blanc():
	if texture_blanc_principale == null:
		var img = Image.create(1, 1, false, Image.FORMAT_RGBA8)
		img.set_pixel(0, 0, Color.WHITE)
		texture_blanc_principale = ImageTexture.create_from_image(img)
	return texture_blanc_principale

func materiel_eau():
	if materiel_eau_principal == null:
		var shader = Shader.new()
		shader.code = SHADER_EAU
		materiel_eau_principal = ShaderMaterial.new()
		materiel_eau_principal.shader = shader
		materiel_eau_principal.set_shader_parameter("eau_couleur", Color(0.10, 0.25, 0.45, 1.0))
	return materiel_eau_principal

func eau_sprite(taille):
	var sprite = Sprite2D.new()
	sprite.texture = texture_blanc()
	sprite.centered = true
	sprite.scale = taille
	sprite.material = materiel_eau()
	return sprite

func rect_poly(parent, pos, size, color):
	var p = Polygon2D.new()
	p.polygon = PackedVector2Array([
		Vector2(-size.x / 2.0, -size.y / 2.0),
		Vector2(size.x / 2.0, -size.y / 2.0),
		Vector2(size.x / 2.0, size.y / 2.0),
		Vector2(-size.x / 2.0, size.y / 2.0)
	])
	p.color = color
	p.position = pos
	parent.add_child(p)
	return p

func forme_octogone(rayon):
	return PackedVector2Array([
		Vector2(-rayon * 0.55, -rayon),
		Vector2(rayon * 0.55, -rayon),
		Vector2(rayon, -rayon * 0.55),
		Vector2(rayon, rayon * 0.55),
		Vector2(rayon * 0.55, rayon),
		Vector2(-rayon * 0.55, rayon),
		Vector2(-rayon, rayon * 0.55),
		Vector2(-rayon, -rayon * 0.55)
	])

func creer_anneau(parent, rayon, couleur, largeur):
	var anneau = Line2D.new()
	var points = PackedVector2Array()
	for a in range(0, 361, 12):
		points.append(Vector2(cos(deg_to_rad(a)), sin(deg_to_rad(a))) * rayon)
	anneau.points = points
	anneau.width = largeur
	anneau.default_color = couleur
	parent.add_child(anneau)
	return anneau

func couleur_pouvoir(type: String) -> Color:
	var couleur = Color.WHITE
	match type:
		"repulsion":
			couleur = Color(1.0, 0.85, 0.2)
		"vie":
			couleur = Color(0.2, 1.0, 0.4)
		"laser":
			couleur = Color(1.0, 0.3, 0.3)
		"attraction":
			couleur = Color(0.7, 0.4, 1.0)
		"propulsion":
			couleur = Color(0.3, 0.8, 1.0)
		"compagnon":
			couleur = Color(1.0, 0.65, 0.80)
	return couleur.lerp(PixelArt.palette_theme(theme_index())["detail"], 0.35)

func creer_visuel_objet(type):
	var token = Node2D.new()
	var theme = theme_index()
	var palette = PixelArt.palette_theme(theme)
	token.set_meta("type", type)
	token.set_meta("theme", theme)
	var couleur = couleur_pouvoir(type)
	var halo = Polygon2D.new()
	halo.polygon = forme_octogone(31.0)
	halo.color = Color(palette["feuillage"][2].r, palette["feuillage"][2].g, palette["feuillage"][2].b, 0.24)
	token.add_child(halo)
	var fond = Polygon2D.new()
	fond.polygon = forme_octogone(24.0)
	fond.color = Color(0.035, 0.045, 0.07, 0.98)
	token.add_child(fond)
	var contour_points = forme_octogone(24.0)
	contour_points.append(contour_points[0])
	var contour = Line2D.new()
	contour.points = contour_points
	contour.width = 4.0
	contour.default_color = palette["detail"]
	token.add_child(contour)
	match type:
		"repulsion":
			creer_anneau(token, 11.0, couleur, 3.0)
			rect_poly(token, Vector2.ZERO, Vector2(5.0, 5.0), Color.WHITE)
		"vie":
			rect_poly(token, Vector2.ZERO, Vector2(8.0, 25.0), couleur)
			rect_poly(token, Vector2.ZERO, Vector2(25.0, 8.0), couleur)
			rect_poly(token, Vector2.ZERO, Vector2(4.0, 17.0), Color(0.85, 1.0, 0.85))
			rect_poly(token, Vector2.ZERO, Vector2(17.0, 4.0), Color(0.85, 1.0, 0.85))
		"laser":
			var laser_externe = Line2D.new()
			laser_externe.points = PackedVector2Array([Vector2(-13, 13), Vector2(13, -13)])
			laser_externe.width = 7.0
			laser_externe.default_color = couleur
			token.add_child(laser_externe)
			var laser_interne = Line2D.new()
			laser_interne.points = PackedVector2Array([Vector2(-13, 13), Vector2(13, -13)])
			laser_interne.width = 3.0
			laser_interne.default_color = Color(1.0, 0.95, 0.85)
			token.add_child(laser_interne)
		"attraction":
			var aimant = Line2D.new()
			aimant.points = PackedVector2Array([
				Vector2(-12, -13),
				Vector2(-12, 7),
				Vector2(0, 15),
				Vector2(12, 7),
				Vector2(12, -13)
			])
			aimant.width = 6.0
			aimant.default_color = couleur
			token.add_child(aimant)
			rect_poly(token, Vector2(-12, -13), Vector2(7.0, 6.0), Color(0.9, 0.85, 1.0))
			rect_poly(token, Vector2(12, -13), Vector2(7.0, 6.0), Color(0.9, 0.85, 1.0))
		"propulsion":
			var eclair = Polygon2D.new()
			eclair.polygon = PackedVector2Array([
				Vector2(3, -18),
				Vector2(-11, 2),
				Vector2(-2, 2),
				Vector2(-6, 18),
				Vector2(13, -5),
				Vector2(3, -5)
			])
			eclair.color = couleur
			token.add_child(eclair)
			var eclair_interne = Polygon2D.new()
			eclair_interne.polygon = PackedVector2Array([
				Vector2(2, -11),
				Vector2(-5, 1),
				Vector2(1, 1),
				Vector2(-2, 10),
				Vector2(7, -2),
				Vector2(1, -2)
			])
			eclair_interne.color = Color(0.85, 0.97, 1.0)
			token.add_child(eclair_interne)
		"compagnon":
			rect_poly(token, Vector2(-8, -5), Vector2(5, 7), couleur)
			rect_poly(token, Vector2(-2, -8), Vector2(5, 7), couleur)
			rect_poly(token, Vector2(5, -5), Vector2(5, 7), couleur)
			rect_poly(token, Vector2(0, 5), Vector2(17, 10), couleur)
	var orbite = Node2D.new()
	orbite.name = "Orbite"
	orbite.add_to_group("pouvoirs_orbites")
	orbite.set_meta("phase", randf() * TAU)
	token.add_child(orbite)
	for i in 3:
		var angle = float(i) * TAU / 3.0
		var particule = rect_poly(orbite, Vector2(cos(angle) * 35.0, sin(angle) * 35.0), Vector2(5.0, 5.0), couleur.lerp(palette["detail"], 0.5))
		particule.rotation = angle
	rect_poly(token, Vector2(-14, -16), Vector2(6.0, 4.0), Color(1, 1, 1, 0.65))
	return token

func creer_mares(joueur):
	var pos = position_libre(joueur)
	positions_obstacles.append(pos)
	var taille = Vector2(randf_range(120, 200), randf_range(80, 140))
	var mare = eau_sprite(taille)
	mare.position = pos
	mare.z_index = -4
	add_child(mare)
	var demi = taille * 0.5
	var contour = Line2D.new()
	contour.points = PackedVector2Array([
		pos + Vector2(-demi.x, -demi.y),
		pos + Vector2(demi.x, -demi.y),
		pos + Vector2(demi.x, demi.y),
		pos + Vector2(-demi.x, demi.y),
		pos + Vector2(-demi.x, -demi.y)
	])
	contour.width = 8.0
	contour.default_color = Color(0.20, 0.18, 0.12)
	contour.z_index = -3
	add_child(contour)
	for i in 5:
		var detail_pos = pos + Vector2(
			randf_range(-taille.x * 0.35, taille.x * 0.35),
			randf_range(-taille.y * 0.35, taille.y * 0.35)
		)
		var detail = rect_poly(
			self,
			detail_pos,
			Vector2(randf_range(8.0, 18.0), randf_range(4.0, 6.0)),
			Color(0.35, 0.65, 0.85, 0.65)
		)
		detail.z_index = -3
		detail.add_to_group("eau_details")
		detail.set_meta("phase", randf() * TAU)

func creer_rivieres(joueur):
	axes_rivieres.clear()
	positions_ponts.clear()
	var nb = mini(Game.niveau - 1, 3)
	for i in nb:
		creer_riviere(joueur, i)

func choisir_axe_riviere(joueur, vertical):
	var extent = Game.largeur_map() if vertical else Game.hauteur_map()
	var position_joueur = Vector2.ZERO
	if is_instance_valid(joueur):
		position_joueur = joueur.position
	var position_sortie = Game.position_sortie()
	var axe_joueur = position_joueur.x if vertical else position_joueur.y
	var axe_sortie = position_sortie.x if vertical else position_sortie.y
	var meilleur = extent * 0.5
	var meilleur_score = -1000000.0
	for fraction in [0.15, 0.25, 0.35, 0.45, 0.55, 0.65, 0.75, 0.85]:
		var candidate = extent * fraction
		if candidate < 220.0 or candidate > extent - 220.0:
			continue
		if abs(candidate - axe_joueur) < 180.0 or abs(candidate - axe_sortie) < 180.0:
			continue
		var distant = true
		for axe in axes_rivieres:
			if abs(candidate - axe) < 360.0:
				distant = false
		if not distant:
			continue
		var score = min(abs(candidate - axe_joueur), abs(candidate - axe_sortie))
		score += randf_range(0.0, 30.0)
		if score > meilleur_score:
			meilleur_score = score
			meilleur = candidate
	return meilleur

func decouper_hors_pont(a, b, pont_pos, direction_pont):
	var da = (a - pont_pos).dot(direction_pont)
	var db = (b - pont_pos).dot(direction_pont)
	var coupes = [0.0, 1.0]
	if abs(db - da) > 0.001:
		for limite in [-DEMI_OUVERTURE_PONT, DEMI_OUVERTURE_PONT]:
			var t = (limite - da) / (db - da)
			if t > 0.0 and t < 1.0:
				coupes.append(t)
	coupes.sort()
	var resultat = []
	for i in range(coupes.size() - 1):
		var t0 = coupes[i]
		var t1 = coupes[i + 1]
		if t1 - t0 < 0.001:
			continue
		var tm = (t0 + t1) * 0.5
		var projection = da + (db - da) * tm
		if abs(projection) >= DEMI_OUVERTURE_PONT:
			resultat.append([a + (b - a) * t0, a + (b - a) * t1])
	return resultat

func cliper_projection(polygone: PackedVector2Array, pont_pos: Vector2, direction: Vector2, limite: float, avant: bool) -> PackedVector2Array:
	var resultat = PackedVector2Array()
	if polygone.size() == 0:
		return resultat
	var precedent = polygone[polygone.size() - 1]
	var projection_precedente = (precedent - pont_pos).dot(direction)
	var dedans_precedent = projection_precedente <= limite
	if not avant:
		dedans_precedent = projection_precedente >= limite
	for point in polygone:
		var projection = (point - pont_pos).dot(direction)
		var dedans = projection <= limite
		if not avant:
			dedans = projection >= limite
		if dedans != dedans_precedent:
			var delta = projection - projection_precedente
			if abs(delta) > 0.0001:
				resultat.append(precedent.lerp(point, (limite - projection_precedente) / delta))
		if dedans:
			resultat.append(point)
		precedent = point
		projection_precedente = projection
		dedans_precedent = dedans
	return resultat

func nettoyer_polygone(polygone: PackedVector2Array) -> PackedVector2Array:
	var resultat = PackedVector2Array()
	for point in polygone:
		if resultat.size() == 0 or resultat[resultat.size() - 1].distance_to(point) > 0.001:
			resultat.append(point)
	if resultat.size() > 1 and resultat[0].distance_to(resultat[resultat.size() - 1]) <= 0.001:
		resultat.remove_at(resultat.size() - 1)
	return resultat

func ajouter_collision_piece(parent: StaticBody2D, polygone: PackedVector2Array, pont_pos: Vector2, direction_pont: Vector2):
	var morceaux = [
		cliper_projection(polygone, pont_pos, direction_pont, -DEMI_OUVERTURE_PONT, true),
		cliper_projection(polygone, pont_pos, direction_pont, DEMI_OUVERTURE_PONT, false)
	]
	for morceau in morceaux:
		var nettoye = nettoyer_polygone(morceau)
		if nettoye.size() < 3:
			continue
		var collision = CollisionPolygon2D.new()
		collision.polygon = nettoye
		parent.add_child(collision)

func creer_collision_riviere(parent: Node2D, points: Array, index_pont: int, largeur: float):
	var corps = StaticBody2D.new()
	parent.add_child(corps)
	var demi_largeur = largeur * 0.5 + 20.0
	var pont_pos = points[index_pont]
	var direction_pont = (points[index_pont + 1] - points[index_pont - 1]).normalized()
	for i in range(points.size() - 1):
		var direction_segment = (points[i + 1] - points[i]).normalized()
		var normal_segment = Vector2(-direction_segment.y, direction_segment.x)
		var a_segment = points[i] - direction_segment * 4.0
		var b_segment = points[i + 1] + direction_segment * 4.0
		var polygone_segment = PackedVector2Array([
			a_segment + normal_segment * demi_largeur,
			b_segment + normal_segment * demi_largeur,
			b_segment - normal_segment * demi_largeur,
			a_segment - normal_segment * demi_largeur
		])
		ajouter_collision_piece(corps, polygone_segment, pont_pos, direction_pont)
	for i in range(points.size()):
		var direction_joint: Vector2
		if i == 0:
			direction_joint = (points[1] - points[0]).normalized()
		elif i == points.size() - 1:
			direction_joint = (points[i] - points[i - 1]).normalized()
		else:
			direction_joint = (points[i + 1] - points[i - 1]).normalized()
		var normal_joint = Vector2(-direction_joint.y, direction_joint.x)
		var a_joint = points[i] - direction_joint * demi_largeur
		var b_joint = points[i] + direction_joint * demi_largeur
		var polygone_joint = PackedVector2Array([
			a_joint + normal_joint * demi_largeur,
			b_joint + normal_joint * demi_largeur,
			b_joint - normal_joint * demi_largeur,
			a_joint - normal_joint * demi_largeur
		])
		ajouter_collision_piece(corps, polygone_joint, pont_pos, direction_pont)

func creer_riviere(joueur, _index):
	var vertical = true
	var largeur_map = Game.largeur_map()
	var hauteur_map = Game.hauteur_map()
	var axe_central = choisir_axe_riviere(joueur, vertical)
	axes_rivieres.append(axe_central)
	var phase = randf() * TAU
	var amplitude = randf_range(25.0, 40.0)
	var points = []
	var pas = 32.0
	if vertical:
		var y_vertical = -80.0
		while y_vertical <= hauteur_map + 80.0:
			var x_vertical = axe_central + sin(y_vertical * 0.009 + phase) * amplitude
			x_vertical += sin(y_vertical * 0.023 + phase * 1.7) * 6.0
			x_vertical = clamp(x_vertical, 70.0, largeur_map - 70.0)
			points.append(Vector2(x_vertical, y_vertical))
			y_vertical += pas
	else:
		var x_horizontal = -80.0
		while x_horizontal <= largeur_map + 80.0:
			var y_horizontal = axe_central + sin(x_horizontal * 0.009 + phase) * amplitude
			y_horizontal += sin(x_horizontal * 0.023 + phase * 1.7) * 6.0
			y_horizontal = clamp(y_horizontal, 70.0, hauteur_map - 70.0)
			points.append(Vector2(x_horizontal, y_horizontal))
			x_horizontal += pas
	if points.size() < 4:
		return
	for p in points:
		rivieres_points.append(p)
	var index_pont = clampi(int(points.size() * 0.5), 2, points.size() - 3)
	var riviere = Node2D.new()
	add_child(riviere)
	var largeur = 112.0
	var pont_pos = points[index_pont]
	positions_ponts.append(pont_pos)
	var direction_pont = (points[index_pont + 1] - points[index_pont - 1]).normalized()
	for i in range(points.size() - 1):
		var a = points[i]
		var b = points[i + 1]
		var milieu = (a + b) * 0.5
		var direction_segment = (b - a).normalized()
		var longueur = a.distance_to(b) + 14.0
		var eau = Sprite2D.new()
		eau.texture = texture_blanc()
		eau.centered = true
		eau.scale = Vector2(largeur, longueur)
		eau.rotation = direction_segment.angle() - PI / 2.0
		eau.position = milieu
		eau.material = materiel_eau()
		eau.z_index = -4
		riviere.add_child(eau)
		if i % 2 == 0:
			creer_details_eau(riviere, a, direction_segment, largeur)
		for morceau in decouper_hors_pont(a, b, pont_pos, direction_pont):
			var debut = morceau[0]
			var fin = morceau[1]
			var milieu_m = (debut + fin) * 0.5
			var direction_m = (fin - debut).normalized()
			var longueur_m = debut.distance_to(fin)
			var normal_m = Vector2(-direction_m.y, direction_m.x)
			for cote in [-1, 1]:
				var position_berge = milieu_m + normal_m * cote * (largeur * 0.5 + 10.0)
				var berge = rect_poly(
					riviere,
					position_berge,
					Vector2(longueur_m, 18.0),
					Color(0.20, 0.18, 0.12)
				)
				berge.rotation = direction_m.angle()
				berge.z_index = -3
				var herbe = rect_poly(
					riviere,
					position_berge + normal_m * cote * 12.0,
					Vector2(longueur_m, 10.0),
					Color(0.10, 0.25, 0.10)
				)
				herbe.rotation = direction_m.angle()
				herbe.z_index = -3
				if randf() < 0.65:
					var pixel_pos = position_berge
					pixel_pos += normal_m * cote * randf_range(-5.0, 5.0)
					pixel_pos += direction_m * randf_range(-longueur_m * 0.4, longueur_m * 0.4)
					var pixel = rect_poly(
						riviere,
						pixel_pos,
						Vector2(randf_range(6.0, 14.0), randf_range(4.0, 10.0)),
						Color(0.36, 0.36, 0.32)
					)
					pixel.rotation = direction_m.angle()
					pixel.z_index = -2
				if randf() < 0.35:
					creer_roseaux(riviere, position_berge, direction_m, normal_m, cote)
	for i in range(1, points.size() - 1):
		var direction_joint = (points[i + 1] - points[i - 1]).normalized()
		var joint = Sprite2D.new()
		joint.texture = texture_blanc()
		joint.centered = true
		joint.scale = Vector2(largeur, 40.0)
		joint.rotation = direction_joint.angle() - PI / 2.0
		joint.position = points[i]
		joint.material = materiel_eau()
		joint.z_index = -4
		riviere.add_child(joint)
	creer_collision_riviere(riviere, points, index_pont, largeur)
	creer_pont(riviere, pont_pos, largeur, direction_pont)

func creer_details_eau(parent, centre, direction, largeur):
	var normal = Vector2(-direction.y, direction.x)
	for i in 4:
		if randf() < 0.75:
			var position_detail = centre
			position_detail += normal * randf_range(-largeur * 0.35, largeur * 0.35)
			position_detail += direction * randf_range(-14.0, 14.0)
			var detail = rect_poly(
				parent,
				position_detail,
				Vector2(randf_range(8.0, 20.0), randf_range(3.0, 6.0)),
				Color(0.55, 0.82, 0.95, randf_range(0.35, 0.65))
			)
			detail.rotation = direction.angle()
			detail.z_index = -3
			detail.add_to_group("eau_details")
			detail.set_meta("phase", randf() * TAU)
	for i in 2:
		if randf() < 0.55:
			var position_ecume = centre + normal * randf_range(-largeur * 0.42, largeur * 0.42)
			var ecume = Line2D.new()
			ecume.add_point(position_ecume - direction * randf_range(4.0, 9.0))
			ecume.add_point(position_ecume + direction * randf_range(4.0, 9.0))
			ecume.width = randf_range(1.5, 3.0)
			ecume.default_color = Color(0.75, 0.92, 1.0, 0.55)
			ecume.z_index = -3
			parent.add_child(ecume)
			ecume.add_to_group("eau_details")
			ecume.set_meta("phase", randf() * TAU)

func creer_roseaux(parent, pos, direction, normal, cote):
	for i in 3:
		var base = pos + normal * cote * randf_range(2.0, 8.0) + direction * randf_range(-8.0, 8.0)
		var roseau = Line2D.new()
		roseau.add_point(base)
		roseau.add_point(base + normal * cote * randf_range(3.0, 7.0) + Vector2(0, -randf_range(8.0, 16.0)))
		roseau.width = 2.0
		roseau.default_color = Color(0.16, 0.36, 0.14)
		roseau.z_index = -2
		parent.add_child(roseau)

func creer_mur_segment(parent, pos, direction, longueur, epaisseur = 20.0):
	var mur = StaticBody2D.new()
	mur.position = pos
	mur.rotation = direction.angle()
	var shape = CollisionShape2D.new()
	var rect = RectangleShape2D.new()
	rect.size = Vector2(longueur, epaisseur)
	shape.shape = rect
	mur.add_child(shape)
	parent.add_child(mur)

func creer_pont(parent, pos, largeur, direction):
	var pont = Node2D.new()
	pont.position = pos
	pont.rotation = direction.angle() - PI / 2.0
	pont.z_index = -2
	parent.add_child(pont)
	rect_poly(
		pont,
		Vector2.ZERO,
		Vector2(largeur + 100.0, 120.0),
		Color(0.20, 0.12, 0.06)
	)
	for i in 7:
		var y_plank = -54.0 + i * 18.0
		var couleur_plank = Color(0.48, 0.31, 0.15)
		if i % 2 != 0:
			couleur_plank = Color(0.40, 0.25, 0.12)
		rect_poly(
			pont,
			Vector2(0, y_plank),
			Vector2(largeur + 88.0, 14.0),
			couleur_plank
		)
	for x_support in [-largeur * 0.5 - 35.0, largeur * 0.5 + 35.0]:
		rect_poly(
			pont,
			Vector2(x_support, 0),
			Vector2(12.0, 130.0),
			Color(0.25, 0.15, 0.07)
		)
	rect_poly(
		pont,
		Vector2(0, -58),
		Vector2(largeur + 100.0, 8.0),
		Color(0.30, 0.18, 0.08)
	)
	rect_poly(
		pont,
		Vector2(0, 58),
		Vector2(largeur + 100.0, 8.0),
		Color(0.30, 0.18, 0.08)
	)
	for x_poteau in [
		-largeur * 0.5 - 35.0,
		-largeur * 0.5,
		largeur * 0.5,
		largeur * 0.5 + 35.0
	]:
		rect_poly(
			pont,
			Vector2(x_poteau, -58),
			Vector2(10.0, 26.0),
			Color(0.25, 0.15, 0.07)
		)
		rect_poly(
			pont,
			Vector2(x_poteau, 58),
			Vector2(10.0, 26.0),
			Color(0.25, 0.15, 0.07)
		)
	for cote in [-1, 1]:
		creer_mur_segment(pont, Vector2(0, cote * 58.0), Vector2.RIGHT, largeur + 100.0, 12.0)

func creer_chemins():
	var palette = PixelArt.palette_theme(theme_index())
	var couleur_terre = palette["sol"][2].lerp(palette["tronc"], 0.35)
	var couleur_pierre = palette["detail"].darkened(0.25)
	for p in 5:
		var x = randf_range(80, Game.largeur_map() - 80)
		var y = randf_range(80, Game.hauteur_map() - 80)
		var direction = randi() % 4
		for i in 60:
			var terre = Polygon2D.new()
			terre.polygon = PackedVector2Array([
				Vector2(-16, -16),
				Vector2(16, -16),
				Vector2(16, 16),
				Vector2(-16, 16)
			])
			terre.color = couleur_terre.lerp(couleur_terre.lightened(0.12), randf())
			terre.position = Vector2(x, y)
			terre.z_index = -6
			add_child(terre)
			if randf() < 0.5:
				var pierre = Polygon2D.new()
				pierre.polygon = PackedVector2Array([
					Vector2(-7, -7),
					Vector2(7, -7),
					Vector2(7, 7),
					Vector2(-7, 7)
				])
				pierre.color = couleur_pierre.lerp(couleur_pierre.lightened(0.12), randf())
				pierre.position = Vector2(x + randf_range(-6, 6), y + randf_range(-6, 6))
				pierre.z_index = -5
				add_child(pierre)
			if randf() < 0.35:
				direction = randi() % 4
			match direction:
				0:
					y -= 32
				1:
					x += 32
				2:
					y += 32
				3:
					x -= 32
			x = clamp(x, 80, Game.largeur_map() - 80)
			y = clamp(y, 80, Game.hauteur_map() - 80)

func creer_nuages():
	for i in 2:
		var nuage = PixelArt.nuage_pixel(Color(0.95, 0.96, 1.0), 0.85)
		var echelle = randf_range(6.0, 10.0)
		nuage.scale = Vector2(echelle, echelle)
		nuage.z_index = 50
		nuage.position = Vector2(
			randf_range(0, Game.largeur_map()),
			randf_range(0, Game.hauteur_map())
		)
		add_child(nuage)
		var ombre = PixelArt.nuage_pixel(Color(0, 0, 0), 0.30)
		ombre.scale = Vector2(echelle * 1.4, echelle * 0.7)
		ombre.z_index = -1
		ombre.position = nuage.position + Vector2(120, 220)
		add_child(ombre)
		nuages.append({"nuage": nuage, "ombre": ombre, "attente": 0.0})

func deplacer_nuages(delta):
	for entree in nuages:
		var nuage = entree["nuage"]
		var ombre = entree["ombre"]
		var attente = entree["attente"]
		if attente > 0:
			attente -= delta
			entree["attente"] = attente
			if attente <= 0:
				nuage.visible = true
				ombre.visible = true
				ombre.position = nuage.position + Vector2(120, 220)
			continue
		nuage.position += VEC_NUAGE * delta
		ombre.position = nuage.position + Vector2(120, 220)
		if nuage.position.x > Game.largeur_map() + 300 or nuage.position.y > Game.hauteur_map() + 300:
			nuage.visible = false
			ombre.visible = false
			nuage.position = Vector2(-300, randf_range(0, Game.hauteur_map()))
			entree["attente"] = randf_range(5.0, 10.0)

func creer_decorations_theme():
	var kinds = [
		["fleur", "fleur", "champignon"],
		["champignon", "cristal", "fleur"],
		["pomme", "fleur", "pierre"],
		["pierre", "racine", "champignon"],
		["cristal", "racine", "champignon"]
	]
	var theme = theme_index()
	var choix = kinds[theme]
	for i in 14:
		var kind = choix[i % choix.size()]
		var decoration = PixelArt.decoration_sprite(kind, theme)
		decoration.position = position_aleatoire()
		decoration.z_index = -2 if i % 3 == 0 else 1
		add_child(decoration)
		decoration.add_to_group("decorations_animees")
		decoration.set_meta("kind", kind)
		decoration.set_meta("phase", randf() * TAU)
		decoration.set_meta("base_position", decoration.position)
		decoration.set_meta("base_scale", decoration.scale)
		if theme == 1 or theme == 4:
			decoration.add_to_group("decorations_lumineuses")

func animer_decorations(_delta):
	for decoration in get_tree().get_nodes_in_group("decorations_animees"):
		if not is_instance_valid(decoration):
			continue
		var kind = str(decoration.get_meta("kind", "fleur"))
		var phase = float(decoration.get_meta("phase", 0.0))
		var base_position: Vector2 = decoration.get_meta("base_position", decoration.position)
		var base_scale: Vector2 = decoration.get_meta("base_scale", decoration.scale)
		match kind:
			"fleur":
				decoration.rotation = sin(temps * 2.0 + phase) * 0.08
			"champignon":
				decoration.scale = base_scale * (1.0 + sin(temps * 2.5 + phase) * 0.04)
			"pomme":
				decoration.position.y = base_position.y + sin(temps * 2.0 + phase) * 3.0
			"cristal":
				decoration.rotation = sin(temps * 1.8 + phase) * 0.12
			"racine":
				decoration.modulate.a = 0.70 + 0.30 * sin(temps * 2.0 + phase)
			"pierre":
				decoration.rotation = sin(temps * 1.2 + phase) * 0.02
		if decoration.is_in_group("decorations_lumineuses"):
			decoration.modulate.a = 0.65 + 0.35 * sin(temps * 2.0 + phase)

func creer_ambience_theme():
	var theme = theme_index()
	var palette = PixelArt.palette_theme(theme)
	for i in 10:
		var particule = Polygon2D.new()
		var taille = randf_range(3.0, 6.0)
		match theme:
			0:
				particule.polygon = PackedVector2Array([Vector2(0, -taille), Vector2(taille, 0), Vector2(0, taille), Vector2(-taille, 0)])
				particule.color = palette["detail"].lerp(Color(0.95, 0.55, 0.75), 0.45)
			1, 4:
				particule.polygon = forme_octogone(taille)
				particule.color = palette["detail"]
			2:
				particule.polygon = PackedVector2Array([Vector2(-taille, -taille * 0.5), Vector2(taille, -taille * 0.5), Vector2(taille, taille * 0.5), Vector2(-taille, taille * 0.5)])
				particule.color = palette["detail"]
			_:
				particule.polygon = PackedVector2Array([Vector2(-taille, -taille), Vector2(taille, -taille), Vector2(taille, taille), Vector2(-taille, taille)])
				particule.color = palette["detail"].darkened(0.20)
		particule.position = position_aleatoire()
		particule.z_index = 3
		add_child(particule)
		particule.add_to_group("ambience_theme")
		particule.set_meta("phase", randf() * TAU)
		particule.set_meta("base_position", particule.position)

func animer_ambience(delta):
	var theme = theme_index()
	for particule in get_tree().get_nodes_in_group("ambience_theme"):
		if not is_instance_valid(particule):
			continue
		var phase = float(particule.get_meta("phase", 0.0))
		var base_position: Vector2 = particule.get_meta("base_position", particule.position)
		match theme:
			0:
				particule.position = base_position + Vector2(sin(temps * 1.7 + phase) * 35.0, cos(temps * 1.4 + phase) * 20.0)
				particule.rotation = sin(temps * 5.0 + phase) * 0.5
			1, 4:
				particule.position = base_position + Vector2(sin(temps + phase) * 15.0, sin(temps * 1.3 + phase) * 25.0)
				particule.modulate.a = 0.35 + 0.65 * (0.5 + 0.5 * sin(temps * 3.0 + phase))
			2:
				particule.position.y += delta * 25.0
				particule.position.x += sin(temps * 2.0 + phase) * delta * 15.0
				particule.rotation += delta * 2.0
				if particule.position.y > zone.end.y:
					particule.position = Vector2(base_position.x, zone.position.y)
			_:
				particule.position = base_position + Vector2(sin(temps * 0.7 + phase) * 45.0, cos(temps * 0.5 + phase) * 10.0)
				particule.modulate.a = 0.25 + 0.35 * (0.5 + 0.5 * sin(temps + phase))

func creer_oiseaux():
	for i in 3:
		var oiseau = PixelArt.oiseau_sprite()
		oiseau.visible = false
		oiseau.z_index = 40
		add_child(oiseau)
		oiseaux.append({"sprite": oiseau, "actif": false, "direction": 1.0, "vitesse": 90.0, "phase": randf() * TAU, "age": 0.0})
	prochain_oiseau = randf_range(4.0, 8.0)

func lancer_oiseaux():
	var joueur = get_tree().get_first_node_in_group("joueur")
	var centre = zone.get_center()
	if is_instance_valid(joueur):
		centre = joueur.global_position
	var direction = 1.0 if randf() < 0.5 else -1.0
	for i in oiseaux.size():
		var entree = oiseaux[i]
		entree["actif"] = true
		entree["direction"] = direction
		entree["vitesse"] = randf_range(75.0, 110.0)
		entree["age"] = 0.0
		var sprite = entree["sprite"]
		sprite.visible = true
		sprite.flip_h = direction < 0.0
		sprite.position = centre + Vector2(-direction * randf_range(420.0, 520.0), (i - 1) * 38.0 + randf_range(-35.0, 35.0))

func animer_oiseaux(delta):
	var actifs = 0
	for entree in oiseaux:
		var sprite = entree["sprite"]
		if not entree["actif"]:
			continue
		actifs += 1
		entree["age"] = float(entree["age"]) + delta
		sprite.position += Vector2(entree["direction"] * entree["vitesse"] * delta, sin(temps * 3.0 + entree["phase"]) * 12.0 * delta)
		sprite.frame = int(temps * 8.0 + entree["phase"]) % 2
		var joueur = get_tree().get_first_node_in_group("joueur")
		if float(entree["age"]) > 8.0 or (is_instance_valid(joueur) and abs(sprite.position.x - joueur.global_position.x) > 650.0):
			entree["actif"] = false
			sprite.visible = false
	if actifs == 0:
		prochain_oiseau -= delta
		if prochain_oiseau <= 0.0:
			lancer_oiseaux()
			prochain_oiseau = randf_range(8.0, 14.0)

func creer_limites():
	var l = Game.largeur_map()
	var h = Game.hauteur_map()
	creer_mur(Rect2(0, 0, l, 30))
	creer_mur(Rect2(0, h - 30, l, 30))
	creer_mur(Rect2(0, 0, 30, h))
	creer_mur(Rect2(l - 30, 0, 30, h))
	creer_haies(l, h)
	creer_grillage(l, h)

func creer_mur(zone_mur):
	var mur = StaticBody2D.new()
	var shape = CollisionShape2D.new()
	var rect = RectangleShape2D.new()
	rect.size = zone_mur.size
	shape.shape = rect
	mur.add_child(shape)
	mur.position = zone_mur.position + zone_mur.size / 2.0
	add_child(mur)

func creer_haies(l, h):
	var couleur = Color(0.08, 0.20, 0.10)
	for x in range(0, int(l), 24):
		for y in [12, h - 12]:
			var buisson = Polygon2D.new()
			var points = PackedVector2Array()
			for a in range(0, 360, 45):
				points.append(Vector2(cos(deg_to_rad(a)), sin(deg_to_rad(a))) * 16)
			buisson.polygon = points
			buisson.color = couleur
			buisson.position = Vector2(x + 12, y)
			buisson.z_index = 1
			add_child(buisson)
	for y in range(0, int(h), 24):
		for x in [12, l - 12]:
			var buisson_vertical = Polygon2D.new()
			var points_vertical = PackedVector2Array()
			for a in range(0, 360, 45):
				points_vertical.append(Vector2(cos(deg_to_rad(a)), sin(deg_to_rad(a))) * 16)
			buisson_vertical.polygon = points_vertical
			buisson_vertical.color = couleur
			buisson_vertical.position = Vector2(x, y + 12)
			buisson_vertical.z_index = 1
			add_child(buisson_vertical)

func creer_grillage(l, h):
	var couleur = Color(0.40, 0.40, 0.42)
	for x in range(0, int(l), 48):
		for y in [30, h - 30]:
			var poteau = Polygon2D.new()
			poteau.polygon = PackedVector2Array([
				Vector2(-3, -18),
				Vector2(3, -18),
				Vector2(3, 18),
				Vector2(-3, 18)
			])
			poteau.color = couleur
			poteau.position = Vector2(x + 24, y)
			poteau.z_index = 2
			add_child(poteau)
	for y in [22, h - 22]:
		var barreau = Polygon2D.new()
		barreau.polygon = PackedVector2Array([
			Vector2(0, -2),
			Vector2(l, -2),
			Vector2(l, 2),
			Vector2(0, 2)
		])
		barreau.color = couleur
		barreau.position = Vector2(0, y)
		barreau.z_index = 2
		add_child(barreau)

func position_aleatoire():
	return Vector2(
		randf_range(zone.position.x, zone.end.x),
		randf_range(zone.position.y, zone.end.y)
	)

func position_libre(joueur):
	for i in 80:
		var pos = position_aleatoire()
		if est_libre(pos, joueur):
			return pos
	return position_aleatoire()

func est_libre(pos, joueur):
	if is_instance_valid(joueur) and pos.distance_to(joueur.position) < 200:
		return false
	if pos.distance_to(Game.position_sortie()) < 150:
		return false
	for rp in rivieres_points:
		if pos.distance_to(rp) < 110:
			return false
	for pont_pos in positions_ponts:
		if pos.distance_to(pont_pos) < 200.0:
			return false
	for p in positions_obstacles:
		if pos.distance_to(p) < 140:
			return false
	return true

func apparaitre(template, joueur):
	var m = template.duplicate()
	add_child(m)
	m.creer_barre_vie()
	m.position = position_libre(joueur)

func creer_obstacles(joueur):
	for i in NB_OBSTACLES:
		var pos = position_libre(joueur)
		positions_obstacles.append(pos)
		var obstacle = StaticBody2D.new()
		obstacle.position = pos
		var shape = CollisionShape2D.new()
		var circle = CircleShape2D.new()
		circle.radius = 30
		shape.shape = circle
		obstacle.add_child(shape)
		match i % 2:
			0:
				creer_arbre(obstacle, i)
			_:
				creer_buisson(obstacle, i)
		add_child(obstacle)

func creer_arbre(obstacle, variant = 0):
	var arbre = PixelArt.arbre_sprite(theme_index(), variant)
	obstacle.add_child(arbre)

func creer_buisson(obstacle, variant = 0):
	var buisson = PixelArt.buisson_sprite(theme_index(), variant)
	obstacle.add_child(buisson)

func creer_objet(type, joueur):
	var pos = position_libre(joueur)
	positions_obstacles.append(pos)
	var objet = Area2D.new()
	objet.position = pos
	var shape = CollisionShape2D.new()
	var circle = CircleShape2D.new()
	circle.radius = 24
	shape.shape = circle
	objet.add_child(shape)
	var token = creer_visuel_objet(type)
	token.z_index = 3
	objet.add_child(token)
	token.add_to_group("objets_visuels")
	token.set_meta("vy", -randf_range(300.0, 500.0))
	token.set_meta("y", 0.0)
	token.set_meta("squash", 0.0)
	token.set_meta("phase", randf() * TAU)
	objet.body_entered.connect(_on_objet_ramasse.bind(objet, type))
	if type == "compagnon":
		objet.add_to_group("pouvoirs_compagnon")
		objet.set_meta("direction", Vector2.RIGHT.rotated(randf() * TAU))
		objet.set_meta("changement", randf_range(2.0, 4.0))
	add_child(objet)
	token.modulate.a = 0.0
	var apparition = create_tween()
	apparition.tween_property(token, "modulate:a", 1.0, 0.35)

func _on_objet_ramasse(corps, objet, type):
	if not corps.is_in_group("joueur"):
		return
	match type:
		"repulsion":
			impulser_repulsi(corps)
			effet_onde(corps.position, RAYON_IMPULSION)
			objet.queue_free()
		"vie":
			if Game.vies < 5:
				Game.vies += 1
				mettre_a_jour_vies()
				effet_impact(corps.position, couleur_pouvoir("vie"))
				objet.queue_free()
				print("Vie regeneree !")
		"laser":
			tir_laser(corps)
			objet.queue_free()
		"attraction":
			attirer_monstre(corps, objet)
		"propulsion":
			corps.activer_boost()
			effet_propulsion(corps)
			objet.queue_free()
		"compagnon":
			if not Game.compagnon_utilise:
				Game.compagnon_utilise = true
				var compagnon = load("res://compagnon.gd").new()
				compagnon.position = corps.position + Vector2(0, -30)
				add_child(compagnon)
				effet_impact(corps.position, couleur_pouvoir("compagnon"))
			objet.queue_free()

func impulser_repulsi(joueur):
	for m in get_tree().get_nodes_in_group("monstres"):
		if not is_instance_valid(m):
			continue
		var diff = m.position - joueur.position
		if diff.length() < RAYON_IMPULSION:
			var dir = Vector2.RIGHT
			if diff.length() > 0:
				dir = diff.normalized()
			m.stun = 0.6
			m.velocity = dir * 700
			m.subir_degats(1, POINTS_REPULSION)
	print("Impulsion repulsive !")

func effet_onde(centre, rayon):
	effet_onde_couleur(centre, rayon, couleur_pouvoir("repulsion"))

func effet_onde_couleur(centre, rayon, couleur):
	var onde = Node2D.new()
	onde.position = centre
	onde.z_index = 20
	add_child(onde)
	var tween = create_tween()
	tween.set_parallel(true)
	tween.tween_property(onde, "rotation", TAU, 0.55)
	for i in 3:
		var teinte = Color(couleur.r, couleur.g, couleur.b, 0.85 - i * 0.18)
		var anneau = creer_anneau(
			onde,
			rayon * (1.0 - i * 0.16),
			teinte,
			10.0 - i * 2.0
		)
		anneau.scale = Vector2(0.08, 0.08)
		var duree = 0.55 + i * 0.08
		var delai = i * 0.08
		tween.tween_property(anneau, "scale", Vector2.ONE, duree).set_delay(delai)
		tween.tween_property(anneau, "modulate:a", 0.0, duree).set_delay(delai)
	var flash = creer_anneau(onde, 38.0, Color(1, 1, 1, 0.9), 8.0)
	flash.scale = Vector2(0.2, 0.2)
	tween.tween_property(flash, "scale", Vector2(2.4, 2.4), 0.25)
	tween.tween_property(flash, "modulate:a", 0.0, 0.25)
	for i in 18:
		var particule = Polygon2D.new()
		var taille = randf_range(3.0, 7.0)
		particule.polygon = PackedVector2Array([
			Vector2(-taille, -taille),
			Vector2(taille, -taille),
			Vector2(taille, taille),
			Vector2(-taille, taille)
		])
		particule.color = Color(couleur.r, couleur.g, couleur.b, 0.9)
		onde.add_child(particule)
		var direction = Vector2.RIGHT.rotated(randf() * TAU)
		var distance_parcourue = randf_range(rayon * 0.45, rayon)
		tween.tween_property(
			particule,
			"position",
			direction * distance_parcourue,
			0.5
		).set_delay(0.04)
		tween.tween_property(particule, "modulate:a", 0.0, 0.5).set_delay(0.04)
	tween.finished.connect(onde.queue_free)

func effet_impact(centre, couleur):
	var impact = Node2D.new()
	impact.position = centre
	impact.z_index = 21
	add_child(impact)
	var anneau = creer_anneau(impact, 36.0, couleur, 5.0)
	anneau.scale = Vector2(0.2, 0.2)
	var tween = create_tween()
	tween.set_parallel(true)
	tween.tween_property(anneau, "scale", Vector2(1.8, 1.8), 0.3)
	tween.tween_property(anneau, "modulate:a", 0.0, 0.3)
	for i in 8:
		var particule = Polygon2D.new()
		var taille = randf_range(2.0, 5.0)
		particule.polygon = PackedVector2Array([
			Vector2(-taille, -taille),
			Vector2(taille, -taille),
			Vector2(taille, taille),
			Vector2(-taille, taille)
		])
		particule.color = Color(couleur.r, couleur.g, couleur.b, 0.9)
		impact.add_child(particule)
		var direction = Vector2.RIGHT.rotated(randf() * TAU)
		tween.tween_property(
			particule,
			"position",
			direction * randf_range(25.0, 60.0),
			0.35
		)
		tween.tween_property(particule, "modulate:a", 0.0, 0.35)
	tween.finished.connect(impact.queue_free)

func creer_laser_ligne(debut, fin, largeur, couleur, parent):
	var laser = Line2D.new()
	laser.add_point(debut)
	laser.add_point(fin)
	laser.width = largeur
	laser.default_color = couleur
	parent.add_child(laser)
	return laser

func tir_laser(joueur):
	var monstres = get_tree().get_nodes_in_group("monstres")
	var cible = null
	var distance_min = INF
	for m in monstres:
		if not is_instance_valid(m):
			continue
		var d = m.position.distance_to(joueur.position)
		if d < distance_min:
			distance_min = d
			cible = m
	if cible == null:
		return
	var effet = Node2D.new()
	add_child(effet)
	var lignes = []
	lignes.append(creer_laser_ligne(
		joueur.position,
		cible.position,
		18.0,
		Color(1.0, 0.1, 0.1, 0.25),
		effet
	))
	lignes.append(creer_laser_ligne(
		joueur.position,
		cible.position,
		10.0,
		Color(1.0, 0.35, 0.2, 0.75),
		effet
	))
	lignes.append(creer_laser_ligne(
		joueur.position,
		cible.position,
		4.0,
		Color(1.0, 0.95, 0.8, 1.0),
		effet
	))
	var projectile = Polygon2D.new()
	projectile.polygon = PackedVector2Array([
		Vector2(-5, -5),
		Vector2(5, -5),
		Vector2(5, 5),
		Vector2(-5, 5)
	])
	projectile.color = Color(1.0, 0.95, 0.8)
	projectile.position = joueur.position
	effet.add_child(projectile)
	var tween = create_tween()
	tween.set_parallel(true)
	for laser in lignes:
		tween.tween_property(laser, "modulate:a", 0.0, 0.35).set_delay(0.08)
		tween.tween_property(laser, "width", 0.5, 0.35).set_delay(0.08)
	tween.tween_property(projectile, "position", cible.position, 0.12)
	tween.tween_property(projectile, "modulate:a", 0.0, 0.12).set_delay(0.12)
	tween.finished.connect(effet.queue_free)
	effet_impact(cible.position, couleur_pouvoir("laser"))
	var diff = cible.position - joueur.position
	var dir = Vector2.RIGHT
	if diff.length() > 0:
		dir = diff.normalized()
	cible.stun = 0.8
	cible.velocity = dir * 800
	cible.subir_degats(1, POINTS_LASER)
	print("Laser sur le monstre le plus proche !")

func attirer_monstre(joueur, objet):
	var monstres = get_tree().get_nodes_in_group("monstres")
	var cible = null
	var distance_min = RAYON_ATTRACTION
	for m in monstres:
		if not is_instance_valid(m):
			continue
		var d = m.position.distance_to(joueur.position)
		if d < distance_min:
			distance_min = d
			cible = m
	if cible == null:
		print("Aucun monstre a proximite")
		return
	var lien = Line2D.new()
	lien.add_point(joueur.position)
	lien.add_point(cible.position)
	lien.width = 6.0
	lien.default_color = Color(0.7, 0.4, 1.0, 0.9)
	add_child(lien)
	var tween_lien = create_tween()
	tween_lien.tween_property(lien, "modulate:a", 0.0, 0.25)
	tween_lien.finished.connect(lien.queue_free)
	effet_impact(cible.position, Color(0.7, 0.4, 1.0))
	objet.queue_free()
	var vers_joueur = (joueur.position - cible.position).normalized()
	cible.position = joueur.position - vers_joueur * 60.0
	print("Attraction !")
	await get_tree().create_timer(0.2).timeout
	if is_instance_valid(cible) and is_instance_valid(joueur):
		var diff = cible.position - joueur.position
		var dir = Vector2.RIGHT
		if diff.length() > 0:
			dir = diff.normalized()
		cible.stun = 0.8
		cible.velocity = dir * 800
		effet_onde_couleur(cible.position, 180.0, Color(0.7, 0.4, 1.0))
		cible.subir_degats(1, POINTS_ATTRACTION)
		print("Repoussement !")

func effet_propulsion(joueur):
	var couleur = couleur_pouvoir("propulsion")
	var effet = Node2D.new()
	effet.position = joueur.position
	effet.z_index = 15
	add_child(effet)
	var direction = Vector2.DOWN
	if is_instance_valid(joueur):
		var vitesse = joueur.velocity
		if vitesse.length() > 1.0:
			direction = -vitesse.normalized()
	var tween = create_tween()
	tween.set_parallel(true)
	for i in 10:
		var ligne = Line2D.new()
		var offset = Vector2(randf_range(-18, 18), randf_range(-18, 18))
		var longueur = randf_range(20, 50)
		ligne.add_point(offset)
		ligne.add_point(offset + direction * longueur)
		ligne.width = randf_range(2, 5)
		ligne.default_color = Color(couleur.r, couleur.g, couleur.b, 0.8)
		effet.add_child(ligne)
		tween.tween_property(
			ligne,
			"position",
			direction * randf_range(40, 90),
			0.35
		)
		tween.tween_property(ligne, "modulate:a", 0.0, 0.35)
	tween.finished.connect(effet.queue_free)

func creer_pieges(joueur):
	var nombre = mini(maxi(Game.niveau - 1, 0), 6)
	for i in nombre:
		var pos = position_libre(joueur)
		positions_obstacles.append(pos)
		var piege = Area2D.new()
		piege.position = pos
		piege.z_index = 2
		var shape = CollisionShape2D.new()
		var circle = CircleShape2D.new()
		circle.radius = 24.0
		shape.shape = circle
		piege.add_child(shape)
		var type = ["herbe", "pierre", "racine"][i % 3]
		var palette = PixelArt.palette_theme(theme_index())
		piege.set_meta("type", type)
		piege.set_meta("phase", randf() * TAU)
		piege.set_meta("declenche", false)
		match type:
			"herbe":
				for j in 5:
					var lame = Line2D.new()
					var x = -16.0 + j * 8.0
					lame.add_point(Vector2(x, 12))
					lame.add_point(Vector2(x + randf_range(-4.0, 4.0), -12.0 - randf_range(0.0, 8.0)))
					lame.width = 3.0
					lame.default_color = palette["feuillage"][2]
					piege.add_child(lame)
			"pierre":
				for j in 3:
					var pic = Polygon2D.new()
					var x = -16.0 + j * 16.0
					pic.polygon = PackedVector2Array([Vector2(x - 7, 12), Vector2(x, -14 - j * 3), Vector2(x + 7, 12)])
					pic.color = palette["detail"].darkened(0.25)
					piege.add_child(pic)
			"racine":
				for j in 3:
					var racine = Line2D.new()
					racine.points = PackedVector2Array([Vector2(-20 + j * 8, 12), Vector2(-10 + j * 8, 0), Vector2(-16 + j * 8, -14)])
					racine.width = 4.0
					racine.default_color = palette["tronc"]
					piege.add_child(racine)
		var anneau = creer_anneau(piege, 24.0, palette["detail"], 2.0)
		anneau.modulate.a = 0.65
		piege.body_entered.connect(_on_piege_entered.bind(piege))
		add_child(piege)
		piege.add_to_group("pieges")

func _on_piege_entered(corps, piege):
	if not corps.is_in_group("joueur") or piege.get_meta("declenche", false):
		return
	piege.set_meta("declenche", true)
	corps.ralenti = 1.4
	corps.velocity *= 0.25
	effet_impact(piege.position, PixelArt.palette_theme(theme_index())["detail"])
	var tween = create_tween()
	tween.set_parallel(true)
	tween.tween_property(piege, "scale", Vector2(1.4, 1.4), 0.15)
	tween.tween_property(piege, "modulate:a", 0.0, 0.3)
	tween.finished.connect(piege.queue_free)

func animer_pieges():
	for piege in get_tree().get_nodes_in_group("pieges"):
		if not is_instance_valid(piege) or piege.get_meta("declenche", false):
			continue
		var phase = float(piege.get_meta("phase", 0.0))
		piege.rotation = sin(temps * 3.0 + phase) * 0.08
		piege.modulate.a = 0.75 + 0.25 * sin(temps * 3.0 + phase)

func positionner_sortie():
	var sortie = get_tree().get_first_node_in_group("sortie")
	if sortie != null:
		sortie.position = Game.position_sortie()

func creer_portail():
	var sortie = get_tree().get_first_node_in_group("sortie")
	if sortie == null:
		return
	for enfant in sortie.get_children():
		if enfant is Sprite2D:
			enfant.queue_free()
	portail = Node2D.new()
	portail.z_index = 2
	sortie.add_child(portail)
	var ouverture = Polygon2D.new()
	var points_ouverture = PackedVector2Array()
	for a in range(0, 361, 10):
		points_ouverture.append(Vector2(cos(deg_to_rad(a)) * 48.0, sin(deg_to_rad(a)) * 68.0))
	ouverture.polygon = points_ouverture
	ouverture.color = Color(0.92, 0.97, 1.0, 0.94)
	ouverture.z_index = -2
	portail.add_child(ouverture)
	var coeur = Polygon2D.new()
	var points_coeur = PackedVector2Array()
	for a in range(0, 361, 10):
		points_coeur.append(Vector2(cos(deg_to_rad(a)) * 32.0, sin(deg_to_rad(a)) * 48.0))
	coeur.polygon = points_coeur
	coeur.color = Color(1, 1, 1, 0.96)
	coeur.z_index = -1
	portail.add_child(coeur)
	anneau1 = Line2D.new()
	var points_anneau1 = PackedVector2Array()
	for a in range(0, 361, 10):
		points_anneau1.append(Vector2(cos(deg_to_rad(a)) * 58.0, sin(deg_to_rad(a)) * 78.0))
	anneau1.points = points_anneau1
	anneau1.width = 5.0
	anneau1.default_color = Color(1.0, 0.95, 0.65, 0.88)
	anneau1.z_index = 1
	portail.add_child(anneau1)
	anneau2 = Line2D.new()
	var points_anneau2 = PackedVector2Array()
	for a in range(0, 361, 10):
		points_anneau2.append(Vector2(cos(deg_to_rad(a)) * 42.0, sin(deg_to_rad(a)) * 58.0))
	anneau2.points = points_anneau2
	anneau2.width = 3.0
	anneau2.default_color = Color(0.65, 0.85, 1.0, 0.82)
	anneau2.z_index = 1
	portail.add_child(anneau2)
	for i in 14:
		var particule = Polygon2D.new()
		var taille = randf_range(3.0, 7.0)
		particule.polygon = forme_octogone(taille)
		particule.color = Color(1.0, 0.95, 0.70, 0.85) if i % 2 == 0 else Color(0.75, 0.90, 1.0, 0.85)
		particule.z_index = 2
		particule.add_to_group("portail_particules")
		particule.set_meta("phase", randf() * TAU)
		particule.set_meta("rayon", Vector2(randf_range(55.0, 85.0), randf_range(70.0, 105.0)))
		particule.set_meta("vitesse", randf_range(0.5, 1.2))
		portail.add_child(particule)
	rect_poly(portail, Vector2(0, 82), Vector2(130, 16), Color(0.72, 0.82, 0.88, 0.85))
	rect_poly(portail, Vector2(0, 94), Vector2(154, 12), Color(0.52, 0.65, 0.72, 0.85))

func nom_du_parc(niveau):
	var noms = [
		"Le parc d'accueil",
		"La lisiere brumeuse",
		"Le vieux verger",
		"La clairiere abandonnee",
		"Le sanctuaire des racines"
	]
	if niveau >= 1 and niveau <= noms.size():
		return noms[niveau - 1]
	return "Parc profond " + str(niveau)

func jouer_transition_niveau(nouveau_niveau: int):
	if transition_en_cours:
		return
	transition_en_cours = true
	var joueur = get_tree().get_first_node_in_group("joueur")
	if is_instance_valid(joueur):
		joueur.process_mode = Node.PROCESS_MODE_DISABLED
	for monstre in get_tree().get_nodes_in_group("monstres"):
		if is_instance_valid(monstre):
			monstre.process_mode = Node.PROCESS_MODE_DISABLED
	var layer = CanvasLayer.new()
	layer.layer = 100
	layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(layer)
	var fond = ColorRect.new()
	fond.color = Color(0.96, 0.98, 1.0, 0.97)
	fond.size = Vector2(720, 1280)
	fond.modulate.a = 0.0
	layer.add_child(fond)
	var fondu = create_tween()
	fondu.tween_property(fond, "modulate:a", 1.0, 0.45)
	var effet_portail = Node2D.new()
	effet_portail.position = Vector2(360, 500)
	layer.add_child(effet_portail)
	for i in 3:
		var anneau = Line2D.new()
		var points = PackedVector2Array()
		for a in range(0, 361, 12):
			points.append(Vector2(cos(deg_to_rad(a)) * (70.0 + i * 35.0), sin(deg_to_rad(a)) * (90.0 + i * 45.0)))
		anneau.points = points
		anneau.width = 6.0 - i
		anneau.default_color = Color(0.65, 0.75, 1.0, 0.85) if i % 2 == 0 else Color(1.0, 0.85, 0.45, 0.85)
		anneau.scale = Vector2(0.2, 0.2)
		effet_portail.add_child(anneau)
		var tween_anneau = create_tween()
		tween_anneau.set_parallel(true)
		tween_anneau.tween_property(anneau, "scale", Vector2.ONE, 0.8).set_delay(i * 0.12)
		tween_anneau.tween_property(anneau, "rotation", TAU * (1.0 if i % 2 == 0 else -1.0), 1.2)
		tween_anneau.tween_property(anneau, "modulate:a", 0.0, 0.8).set_delay(0.5)
	var titre = Label.new()
	titre.text = "PARC " + str(nouveau_niveau)
	titre.add_theme_font_size_override("font_size", 72)
	titre.add_theme_color_override("font_color", Color(0.12, 0.20, 0.32))
	titre.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	titre.position = Vector2(0, 450)
	titre.size = Vector2(720, 100)
	titre.pivot_offset = Vector2(360, 50)
	titre.scale = Vector2(0.5, 0.5)
	layer.add_child(titre)
	var sous_titre = Label.new()
	sous_titre.text = "LE PORTAIL S'OUVRE"
	sous_titre.add_theme_font_size_override("font_size", 28)
	sous_titre.add_theme_color_override("font_color", Color(0.30, 0.40, 0.50))
	sous_titre.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sous_titre.position = Vector2(0, 565)
	sous_titre.size = Vector2(720, 50)
	layer.add_child(sous_titre)
	var bouton = Button.new()
	bouton.text = "Suivant"
	bouton.add_theme_font_size_override("font_size", 32)
	bouton.position = Vector2(260, 650)
	bouton.size = Vector2(200, 60)
	bouton.pressed.connect(_on_bouton_suivant.bind(nouveau_niveau))
	style_bouton(bouton)
	layer.add_child(bouton)
	var tween = create_tween()
	tween.tween_property(titre, "scale", Vector2.ONE, 0.6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func _on_bouton_suivant(nouveau_niveau: int):
	Game.niveau = nouveau_niveau
	Game.cle_trouvee = false
	get_tree().paused = false
	get_tree().call_deferred("reload_current_scene")

func creer_labels():
	var layer = CanvasLayer.new()
	layer.layer = 5
	layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(layer)
	var palette = PixelArt.palette_theme(theme_index())
	var dashboard = Panel.new()
	dashboard.position = Vector2(16, 16)
	dashboard.size = Vector2(688, 82)
	dashboard.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style = StyleBoxFlat.new()
	style.bg_color = Color(0.025, 0.055, 0.07, 0.90)
	style.border_color = palette["detail"]
	style.border_width_left = 2
	style.border_width_top = 2
	style.border_width_right = 2
	style.border_width_bottom = 2
	style.corner_radius_top_left = 14
	style.corner_radius_top_right = 14
	style.corner_radius_bottom_left = 14
	style.corner_radius_bottom_right = 14
	dashboard.add_theme_stylebox_override("panel", style)
	layer.add_child(dashboard)
	label_score = Label.new()
	label_score.text = "Score : 0"
	label_score.position = Vector2(34, 34)
	label_score.add_theme_font_size_override("font_size", 28)
	label_score.add_theme_color_override("font_color", palette["detail"])
	layer.add_child(label_score)
	label_vies = Label.new()
	label_vies.text = "Vies : " + str(Game.vies)
	label_vies.position = Vector2(510, 34)
	label_vies.add_theme_font_size_override("font_size", 28)
	label_vies.add_theme_color_override("font_color", palette["feuillage"][3])
	label_vies.add_to_group("label_vies")
	layer.add_child(label_vies)
	label_niveau = Label.new()
	label_niveau.text = "PARC " + str(Game.niveau)
	label_niveau.position = Vector2(220, 28)
	label_niveau.size = Vector2(280, 50)
	label_niveau.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label_niveau.add_theme_font_size_override("font_size", 32)
	label_niveau.add_theme_color_override("font_color", palette["detail"])
	label_niveau.add_theme_color_override("font_outline_color", palette["feuillage"][0])
	label_niveau.add_theme_constant_override("outline_size", 5)
	layer.add_child(label_niveau)
	var bouton_pause = Button.new()
	bouton_pause.text = "II"
	bouton_pause.position = Vector2(638, 30)
	bouton_pause.size = Vector2(48, 48)
	bouton_pause.process_mode = Node.PROCESS_MODE_ALWAYS
	style_bouton(bouton_pause)
	bouton_pause.pressed.connect(basculer_pause)
	layer.add_child(bouton_pause)
	creer_icone_cle(layer)

func mettre_a_jour_vies():
	if is_instance_valid(label_vies):
		label_vies.text = "Vies : " + str(Game.vies)

func style_bouton(bouton: Button):
	var palette = PixelArt.palette_theme(theme_index())
	var normal = StyleBoxFlat.new()
	normal.bg_color = palette["feuillage"][1].darkened(0.30)
	normal.border_color = palette["detail"]
	normal.border_width_left = 3
	normal.border_width_top = 3
	normal.border_width_right = 3
	normal.border_width_bottom = 3
	normal.corner_radius_top_left = 12
	normal.corner_radius_top_right = 12
	normal.corner_radius_bottom_left = 12
	normal.corner_radius_bottom_right = 12
	bouton.add_theme_stylebox_override("normal", normal)
	var survol = normal.duplicate() as StyleBoxFlat
	survol.bg_color = palette["feuillage"][2].darkened(0.15)
	bouton.add_theme_stylebox_override("hover", survol)
	var presse = normal.duplicate() as StyleBoxFlat
	presse.bg_color = palette["feuillage"][0]
	bouton.add_theme_stylebox_override("pressed", presse)
	bouton.add_theme_color_override("font_color", Color(1.0, 0.95, 0.75))
	bouton.add_theme_color_override("font_hover_color", Color.WHITE)
	bouton.add_theme_color_override("font_pressed_color", Color(0.75, 0.95, 0.85))

func creer_chien_menu(parent: CanvasLayer) -> Sprite2D:
	var chien = load("res://menu_dog.gd").new() as Sprite2D
	chien.texture = load("res://assets/the_frenchy_menu_anim.png") as Texture2D
	chien.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	chien.scale = Vector2(0.8, 0.8)
	chien.process_mode = Node.PROCESS_MODE_ALWAYS
	chien.position = Vector2(360, 500)
	parent.add_child(chien)
	return chien

func afficher_menu():
	get_tree().paused = true
	menu_layer = CanvasLayer.new()
	menu_layer.layer = 50
	menu_layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(menu_layer)
	var palette = PixelArt.palette_theme(theme_index())
	var fond = ColorRect.new()
	fond.color = palette["feuillage"][0].darkened(0.55)
	fond.size = Vector2(720, 1280)
	menu_layer.add_child(fond)
	var accent = ColorRect.new()
	accent.color = Color(palette["detail"].r, palette["detail"].g, palette["detail"].b, 0.35)
	accent.position = Vector2(160, 305)
	accent.size = Vector2(400, 2)
	menu_layer.add_child(accent)
	var logo = Sprite2D.new()
	logo.texture = load("res://assets/the_frenchy_logo.png") as Texture2D
	logo.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	logo.position = Vector2(360, 220)
	menu_layer.add_child(logo)
	var sous_titre = Label.new()
	sous_titre.text = "UNE AVENTURE DE BOULEDOGUE"
	sous_titre.add_theme_font_size_override("font_size", 22)
	sous_titre.add_theme_color_override("font_color", palette["feuillage"][3])
	sous_titre.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sous_titre.position = Vector2(0, 325)
	sous_titre.size = Vector2(720, 40)
	menu_layer.add_child(sous_titre)
	menu_chien = creer_chien_menu(menu_layer)
	menu_chien.position = Vector2(360, 500)
	var score_label = Label.new()
	score_label.text = "MEILLEUR SCORE  " + str(Game.meilleur_score)
	score_label.add_theme_font_size_override("font_size", 24)
	score_label.add_theme_color_override("font_color", palette["feuillage"][3])
	score_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	score_label.position = Vector2(0, 650)
	score_label.size = Vector2(720, 40)
	menu_layer.add_child(score_label)
	var bouton = Button.new()
	bouton.text = "JOUER"
	bouton.add_theme_font_size_override("font_size", 32)
	bouton.position = Vector2(240, 730)
	bouton.size = Vector2(240, 64)
	style_bouton(bouton)
	bouton.pressed.connect(_on_jouer)
	menu_layer.add_child(bouton)
	var indice = Label.new()
	indice.text = "ÉCHAP : PAUSE"
	indice.add_theme_font_size_override("font_size", 20)
	indice.add_theme_color_override("font_color", palette["detail"].darkened(0.15))
	indice.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	indice.position = Vector2(0, 850)
	indice.size = Vector2(720, 40)
	menu_layer.add_child(indice)

func _on_jouer():
	if is_instance_valid(menu_layer):
		menu_layer.queue_free()
	menu_layer = null
	menu_chien = null
	get_tree().paused = false

func basculer_pause():
	if transition_en_cours:
		return
	if is_instance_valid(pause_layer):
		_on_reprendre()
		return
	if get_tree().paused:
		return
	_afficher_pause()

func _afficher_pause():
	get_tree().paused = true
	pause_layer = CanvasLayer.new()
	pause_layer.layer = 60
	pause_layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(pause_layer)
	var fond = ColorRect.new()
	fond.color = Color(0.015, 0.04, 0.06, 0.88)
	fond.size = Vector2(720, 1280)
	pause_layer.add_child(fond)
	var titre = Label.new()
	titre.text = "PAUSE"
	titre.add_theme_font_size_override("font_size", 64)
	titre.add_theme_color_override("font_color", Color(1.0, 0.90, 0.60))
	titre.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	titre.position = Vector2(0, 400)
	titre.size = Vector2(720, 100)
	pause_layer.add_child(titre)
	var reprendre = Button.new()
	reprendre.text = "Reprendre"
	reprendre.add_theme_font_size_override("font_size", 32)
	reprendre.position = Vector2(220, 590)
	reprendre.size = Vector2(280, 64)
	style_bouton(reprendre)
	reprendre.pressed.connect(_on_reprendre)
	pause_layer.add_child(reprendre)
	var annuler = Button.new()
	annuler.text = "Annuler et retour au menu"
	annuler.add_theme_font_size_override("font_size", 26)
	annuler.position = Vector2(160, 700)
	annuler.size = Vector2(400, 64)
	style_bouton(annuler)
	annuler.pressed.connect(_on_retour_menu)
	pause_layer.add_child(annuler)

func _on_reprendre():
	get_tree().paused = false
	if is_instance_valid(pause_layer):
		pause_layer.queue_free()
	pause_layer = null

func game_over():
	Game.sauvegarder_score()
	if is_instance_valid(menu_layer):
		menu_layer.queue_free()
	if is_instance_valid(pause_layer):
		pause_layer.queue_free()
	get_tree().paused = true
	var layer = CanvasLayer.new()
	layer.layer = 70
	layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(layer)
	var fond = ColorRect.new()
	fond.color = Color(0.04, 0.06, 0.09, 0.96)
	fond.size = Vector2(720, 1280)
	layer.add_child(fond)
	var titre = Label.new()
	titre.text = "GAME OVER"
	titre.add_theme_font_size_override("font_size", 64)
	titre.add_theme_color_override("font_color", Color(1.0, 0.65, 0.45))
	titre.position = Vector2(200, 500)
	layer.add_child(titre)
	var score_label = Label.new()
	score_label.text = "Score : " + str(Game.score)
	score_label.add_theme_font_size_override("font_size", 40)
	score_label.add_theme_color_override("font_color", Color(0.75, 0.95, 0.80))
	score_label.position = Vector2(250, 600)
	layer.add_child(score_label)
	var bouton = Button.new()
	bouton.text = "Retour au menu"
	bouton.add_theme_font_size_override("font_size", 32)
	bouton.position = Vector2(220, 700)
	style_bouton(bouton)
	bouton.pressed.connect(_on_retour_menu)
	layer.add_child(bouton)

func _on_retour_menu():
	Game.sauvegarder_score()
	Game.niveau = 1
	Game.vies = 5
	Game.score = 0
	Game.cle_trouvee = false
	Game.compagnon_utilise = false
	Engine.time_scale = 1.0
	if is_instance_valid(menu_layer):
		menu_layer.queue_free()
	if is_instance_valid(pause_layer):
		pause_layer.queue_free()
	menu_layer = null
	pause_layer = null
	menu_chien = null
	get_tree().paused = false
	get_tree().call_deferred("reload_current_scene")

func creer_coffre(joueur):
	var pos = position_libre(joueur)
	positions_obstacles.append(pos)
	var coffre = Area2D.new()
	coffre.position = pos
	coffre.z_index = 1
	var shape = CollisionShape2D.new()
	var rect = RectangleShape2D.new()
	rect.size = Vector2(48, 36)
	shape.shape = rect
	coffre.add_child(shape)
	rect_poly(coffre, Vector2(0, 4), Vector2(48, 28), Color(0.35, 0.20, 0.08))
	rect_poly(coffre, Vector2(0, 0), Vector2(8, 10), Color(1, 0.85, 0.2))
	coffre.body_entered.connect(_on_coffre_ouvert.bind(coffre))
	add_child(coffre)
	var couvercle = rect_poly(coffre, Vector2(0, -10), Vector2(48, 12), Color(0.45, 0.28, 0.12))
	couvercle.name = "Couvercle"

func _on_coffre_ouvert(corps, coffre):
	if not corps.is_in_group("joueur"):
		return
	if coffre.get_meta("ouvert", false):
		return
	coffre.set_meta("ouvert", true)
	coffre.set_deferred("monitoring", false)
	var couvercle = coffre.get_node("Couvercle") as Polygon2D
	var tween = create_tween()
	tween.set_parallel(true)
	tween.tween_property(couvercle, "rotation", -0.9, 0.4)
	tween.tween_property(couvercle, "position:y", -18.0, 0.4)
	await get_tree().create_timer(0.4).timeout
	if not is_instance_valid(coffre):
		return
	Game.cle_trouvee = true
	effet_impact(coffre.position, Color(1, 0.85, 0.2))
	afficher_cle()

func dessiner_cle(parent: Node2D):
	var couleur = PixelArt.palette_theme(theme_index())["detail"].lerp(Color(1, 0.85, 0.2), 0.55)
	var anneau_cle = creer_anneau(parent, 12.0, couleur, 5.0)
	anneau_cle.position = Vector2(-12, 0)
	rect_poly(parent, Vector2(10, 0), Vector2(28, 6), couleur)
	rect_poly(parent, Vector2(20, 6), Vector2(6, 10), couleur)
	rect_poly(parent, Vector2(-14, -4), Vector2(5, 3), Color(1, 1, 0.85, 0.85))

func creer_icone_cle(layer: CanvasLayer):
	var palette = PixelArt.palette_theme(theme_index())
	var case_stuff = Panel.new()
	case_stuff.position = Vector2(570, 1110)
	case_stuff.size = Vector2(110, 110)
	case_stuff.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style = StyleBoxFlat.new()
	style.bg_color = Color(0.035, 0.07, 0.09, 0.92)
	style.border_color = palette["detail"]
	style.border_width_left = 3
	style.border_width_top = 3
	style.border_width_right = 3
	style.border_width_bottom = 3
	case_stuff.add_theme_stylebox_override("panel", style)
	layer.add_child(case_stuff)
	var label = Label.new()
	label.text = "STUFF"
	label.position = Vector2(570, 1225)
	label.size = Vector2(110, 30)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 20)
	label.add_theme_color_override("font_color", palette["detail"])
	layer.add_child(label)
	icone_cle = Node2D.new()
	icone_cle.position = Vector2(625, 1165)
	icone_cle.visible = false
	icone_cle.scale = Vector2(0.75, 0.75)
	layer.add_child(icone_cle)
	dessiner_cle(icone_cle)

func afficher_cle():
	if not is_instance_valid(icone_cle) or cle_en_animation:
		return
	cle_en_animation = true
	icone_cle.visible = false
	var layer = CanvasLayer.new()
	layer.layer = 30
	layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(layer)
	var popup = Node2D.new()
	layer.add_child(popup)
	dessiner_cle(popup)
	var position_ecran = Vector2(360, 500)
	var joueur = get_tree().get_first_node_in_group("joueur")
	if is_instance_valid(joueur):
		position_ecran = get_viewport().get_canvas_transform() * joueur.global_position
	position_ecran.x = clampf(position_ecran.x, 100.0, 620.0)
	position_ecran.y = clampf(position_ecran.y, 150.0, 1000.0)
	popup.position = position_ecran
	popup.scale = Vector2(0.25, 0.25)
	popup.modulate.a = 0.0
	var apparition = create_tween()
	apparition.set_parallel(true)
	apparition.tween_property(popup, "scale", Vector2(2.4, 2.4), 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	apparition.tween_property(popup, "rotation", TAU, 0.8)
	apparition.tween_property(popup, "modulate:a", 1.0, 0.20)
	await get_tree().create_timer(1.0).timeout
	if not is_inside_tree() or not is_instance_valid(popup) or not is_instance_valid(icone_cle):
		cle_en_animation = false
		if is_instance_valid(layer):
			layer.queue_free()
		return
	var rangement = create_tween()
	rangement.set_parallel(true)
	rangement.tween_property(popup, "position", icone_cle.position, 0.45)
	rangement.tween_property(popup, "scale", Vector2(0.75, 0.75), 0.45)
	rangement.tween_property(popup, "modulate:a", 0.0, 0.45)
	await rangement.finished
	if not is_inside_tree():
		return
	if is_instance_valid(layer):
		layer.queue_free()
	icone_cle.visible = true
	icone_cle.scale = Vector2(1.2, 1.2)
	var rangement_icone = create_tween()
	rangement_icone.tween_property(icone_cle, "scale", Vector2(0.75, 0.75), 0.25)
	cle_en_animation = false
