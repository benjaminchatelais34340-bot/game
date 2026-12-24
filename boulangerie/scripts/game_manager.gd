extends Node

signal argent_change
signal pain_change
signal jour_change
signal show_interior
signal show_village

var argent := 100.0
var pain := 0
var jour := 1
var clients_serves := 0
var clients_perdus := 0
var argent_gagne_jour := 0.0

var four_level := 1
var machine_level := 1
var taille_level := 1
var nb_vendeurs := 1
var nb_boulangers := 1

const DUREE_JOUR := 80.0
var temps_jour := 0.0
var jour_actif := true

func capacite_four() -> int:
	return 3 + four_level * 2

func vitesse_cuisson() -> float:
	return max(0.6, 2.6 - four_level * 0.22)

func vitesse_preparation() -> float:
	return max(0.5, 2.2 - machine_level * 0.2)

func capacite_clients() -> int:
	return 3 + taille_level * 2

func prix_pain() -> int:
	return 2 + taille_level

func clients_du_jour() -> int:
	return 5 + jour * 3 + taille_level * 2

func cout_four() -> int:
	return 60 + four_level * 70

func cout_machine() -> int:
	return 50 + machine_level * 60

func cout_taille() -> int:
	return 100 + taille_level * 120

func cout_vendeur() -> int:
	return 40 + nb_vendeurs * 60

func cout_boulanger() -> int:
	return 40 + nb_boulangers * 60

func ajouter_argent(m: float) -> void:
	argent += m
	argent_gagne_jour += m
	argent_change.emit()

func ajouter_pain(n: int) -> void:
	pain += n
	pain_change.emit()

func prendre_pain() -> bool:
	if pain > 0:
		pain -= 1
		pain_change.emit()
		return true
	return false

func acheter(cout: int) -> bool:
	if argent >= cout:
		argent -= cout
		argent_change.emit()
		return true
	return false

func nouveau_jour() -> void:
	jour += 1
	temps_jour = 0.0
	clients_serves = 0
	clients_perdus = 0
	argent_gagne_jour = 0.0
	jour_actif = true
	jour_change.emit()

func percent_jour() -> float:
	return clampf(temps_jour / DUREE_JOUR, 0.0, 1.0)
