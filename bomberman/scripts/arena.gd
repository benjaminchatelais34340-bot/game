extends Node2D
const PixelFactory = preload("res://scripts/pixel_factory.gd")
const Player = preload("res://scripts/player.gd")
const Enemy = preload("res://scripts/enemy.gd")

const TILE := 64
const COLS := 15
const ROWS := 10
const ORIGIN := Vector2(160, 80)
const VIDE := 0
const DUR := 1
const TENDRE := 2

signal joueur_touche
signal niveau_termine

var grille := []
var sprites_blocs := []
var joueur: Node2D
var ennemis := []
var bombes := []
var explosions := []
var bonus := []

func _ready() -> void:
	generer(1)

func cell_vers_pos(c: Vector2i) -> Vector2:
	return ORIGIN + Vector2(c.x * TILE + TILE / 2.0, c.y * TILE + TILE / 2.0)

func pos_vers_cell(p: Vector2) -> Vector2i:
	return Vector2i(int((p.x - ORIGIN.x) / TILE), int((p.y - ORIGIN.y) / TILE))

func dans_grille(c: Vector2i) -> bool:
	return c.x >= 0 and c.y >= 0 and c.x < COLS and c.y < ROWS

func generer(niveau: int) -> void:
	for e in ennemis:
		if is_instance_valid(e):
			e.queue_free()
	for b in bombes:
		if is_instance_valid(b["sprite"]):
			b["sprite"].queue_free()
	for x in explosions:
		for s in x["sprites"]:
			if is_instance_valid(s):
				s.queue_free()
	for b in bonus:
		if is_instance_valid(b["sprite"]):
			b["sprite"].queue_free()
	bombes.clear()
	explosions.clear()
	bonus.clear()
	grille.clear()
	sprites_blocs.clear()
	for y in ROWS:
		var ligne := []
		var ligne_s := []
		for x in COLS:
			var v := VIDE
			if x == 0 or y == 0 or x == COLS - 1 or y == ROWS - 1:
				v = DUR
			elif x % 2 == 0 and y % 2 == 0:
				v = DUR
			elif randf() < 0.55 and not (x <= 2 and y <= 2):
				v = TENDRE
			ligne.append(v)
			ligne_s.append(null)
		grille.append(ligne)
		sprites_blocs.append(ligne_s)
	var fond := TextureRect.new()
	fond.texture = PixelFactory.sol()
	fond.stretch_mode = TextureRect.STRETCH_TILE
	fond.position = ORIGIN
	fond.size = Vector2(COLS * TILE, ROWS * TILE)
	fond.z_index = -10
	add_child(fond)
	for y in ROWS:
		for x in COLS:
			if grille[y][x] != VIDE:
				creer_bloc(Vector2i(x, y))
	if joueur == null:
		joueur = Player.new()
		joueur.arena = self
		add_child(joueur)
	else:
		joueur.cell = Vector2i(1, 1)
		joueur.cible = Vector2i(-1, -1)
		joueur.position = cell_vers_pos(joueur.cell)
		joueur.invincible = 2.0
	joueur.visible = true
	apparaitre_ennemis(2 + niveau * 2)

func creer_bloc(c: Vector2i) -> void:
	var s := Sprite2D.new()
	s.texture = PixelFactory.pilier() if grille[c.y][c.x] == DUR else PixelFactory.caisse()
	s.position = cell_vers_pos(c)
	s.z_index = 1
	add_child(s)
	sprites_blocs[c.y][c.x] = s

func detruire_bloc(c: Vector2i) -> void:
	grille[c.y][c.x] = VIDE
	var s = sprites_blocs[c.y][c.x]
	if is_instance_valid(s):
		s.queue_free()
	sprites_blocs[c.y][c.x] = null
	G.ajouter_score(10)
	if randf() < 0.35:
		poser_bonus(c, ["bombe", "portee", "vitesse"].pick_random())

func poser_bonus(c: Vector2i, type: String) -> void:
	var s := Sprite2D.new()
	var couleur := Color(0.9, 0.3, 0.2) if type == "bombe" else (Color(1.0, 0.6, 0.1) if type == "portee" else Color(0.2, 0.7, 0.9))
	s.texture = PixelFactory.bonus("bonus_" + type, couleur, type)
	s.position = cell_vers_pos(c)
	s.z_index = 2
	add_child(s)
	bonus.append({"cell": c, "type": type, "sprite": s})

func bombe_sur_cell(c: Vector2i):
	for b in bombes:
		if b["cell"] == c:
			return b
	return null

func ennemi_sur_cell(c: Vector2i):
	for e in ennemis:
		if is_instance_valid(e) and e.cell == c and e.cible.x < 0:
			return e
	return null

func peut_aller(c: Vector2i) -> int:
	if not dans_grille(c):
		return 1
	if grille[c.y][c.x] != VIDE:
		return 1
	if ennemi_sur_cell(c) != null:
		return 2
	return 0

func apparaitre_ennemis(n: int) -> void:
	var places := []
	for y in ROWS:
		for x in COLS:
			var c := Vector2i(x, y)
			if grille[y][x] == VIDE and abs(x - 1) + abs(y - 1) > 6:
				places.append(c)
	for i in n:
		if places.is_empty():
			break
		var c: Vector2i = places.pop_at(randi() % places.size())
		var e = Enemy.new()
		e.arena = self
		e.cell = c
		e.position = cell_vers_pos(c)
		e.type = i % 2
		e.fuse = 5.0 + randf() * 4.0
		e.intervalle = max(0.35, 0.85 - G.niveau * 0.05)
		add_child(e)
		ennemis.append(e)

func poser_bombe(c: Vector2i) -> void:
	if bombe_sur_cell(c) != null:
		return
	var actives := 0
	for b in bombes:
		actives += 1
	if actives >= G.bombes_max:
		return
	var s := Sprite2D.new()
	s.texture = PixelFactory.bombe()
	s.position = cell_vers_pos(c)
	s.z_index = 3
	add_child(s)
	bombes.append({"cell": c, "portee": G.portee, "timer": 2.0, "sprite": s})

func exploser(c: Vector2i, portee: int) -> void:
	var cells := [c]
	var dirs := [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]
	for d in dirs:
		for i in range(1, portee + 1):
			var cc = c + d * i
			if not dans_grille(cc):
				break
			if grille[cc.y][cc.x] == DUR:
				break
			cells.append(cc)
			if grille[cc.y][cc.x] == TENDRE:
				detruire_bloc(cc)
				break
	var sprites := []
	for cc in cells:
		var s := Sprite2D.new()
		s.texture = PixelFactory.explosion()
		s.position = cell_vers_pos(cc)
		s.z_index = 5
		add_child(s)
		sprites.append(s)
	explosions.append({"cells": cells, "timer": 0.45, "sprites": sprites})
	for b in bombes.duplicate():
		if cells.has(b["cell"]):
			b["timer"] = 0.01
	if joueur != null and cells.has(joueur.cell) and joueur.invincible <= 0.0:
		joueur_touche.emit()
	for e in ennemis.duplicate():
		if is_instance_valid(e) and cells.has(e.cell):
			tuer_ennemi(e)

func tuer_ennemi_silencieux(e: Node2D) -> void:
	ennemis.erase(e)
	e.queue_free()

func tuer_ennemi(e: Node2D) -> void:
	ennemis.erase(e)
	e.queue_free()
	G.ajouter_score(100)
	if randf() < 0.25:
		poser_bonus(e.cell, ["bombe", "portee", "vitesse"].pick_random())

func update(delta: float, dir: Vector2i) -> void:
	if joueur != null and joueur.visible:
		joueur.update(delta, dir)
	for e in ennemis.duplicate():
		if is_instance_valid(e):
			e.update(delta)
	for b in bombes.duplicate():
		b["timer"] -= delta
		if b["timer"] <= 0.0:
			var c: Vector2i = b["cell"]
			var portee: int = b["portee"]
			var s = b["sprite"]
			bombes.erase(b)
			if is_instance_valid(s):
				s.queue_free()
			exploser(c, portee)
	for x in explosions.duplicate():
		x["timer"] -= delta
		if x["timer"] <= 0.0:
			for s in x["sprites"]:
				if is_instance_valid(s):
					s.queue_free()
			explosions.erase(x)
	verifier_bonus()
	if ennemis.is_empty():
		niveau_termine.emit()

func verifier_bonus() -> void:
	if joueur == null:
		return
	for b in bonus.duplicate():
		if b["cell"] == joueur.cell:
			match b["type"]:
				"bombe": G.bombes_max += 1
				"portee": G.portee += 1
				"vitesse": G.vitesse += 0.6
			G.ajouter_score(25)
			G.hud_changed.emit()
			if is_instance_valid(b["sprite"]):
				b["sprite"].queue_free()
			bonus.erase(b)

func reinitialiser_joueur() -> void:
	joueur.cell = Vector2i(1, 1)
	joueur.cible = Vector2i(-1, -1)
	joueur.position = cell_vers_pos(joueur.cell)
	joueur.invincible = 2.0
