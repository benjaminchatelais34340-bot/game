# Aile de Pixel — Prototype jouable (Godot 4)

Avion **vu de côté**, contrôlé **directement en position** avec les touches.
Vue fixe : tout le niveau est visible à l'écran, l'avion reste dans la zone de jeu.

## Lancer le jeu

1. Installer [Godot 4.2+](https://godotengine.org).
2. `Importer` → dossier `aile-de-pixel` (fichier `project.godot`).
3. **F5**. En cas de doute : supprimer le dossier `.godot/` puis réimporter.

## Contrôles

| Touche | Action |
|---|---|
| **Flèches / WASD** | déplacer l'avion (4 directions) |
| **R** | recommencer |

L'avion se déplace à 260 px/s dans la direction des touches, et son nez s'incline
selon le déplacement vertical. Sans touche, il reste sur place.

## Objectif

Poser l'avion sur la **PISTE grise** (à droite) :
- contact avec la piste à vitesse verticale faible (≤ 140) → **atterrissage réussi**, 1 à 3 étoiles ;
- contact trop brutal → « trop brutal » ;
- contact avec le sol vert ailleurs → crash.

Astuce : approche la piste **horizontalement** (touche droite/gauche seule) ou
descends par petites impulsions pour rester sous le seuil de vitesse verticale.

## Écrans et repères

- En haut à gauche : **altitude** en mètres. En haut à droite : **distance à la piste**.
- Le mot **PISTE** flotte au-dessus de la bande grise.
- L'objectif s'affiche 6 secondes au départ, les commandes en bas de l'écran.

## Technique

- `scripts/plane.gd` (`class_name Plane`, `CharacterBody2D`) : déplacement direct
  `Input.get_vector(...)`, limites de zone, inclinaison visuelle, signal `touched_surface`.
- `scripts/level_controller.gd` : score d'atterrissage, crash, redémarrage.
- `scenes/game/level.tscn` : caméra **fixe** centrée (640, 360), monde 1280×720,
  sol + piste, HUD. L'avion est dessiné en `Polygon2D` (corps jaune, aile et dérive
  orange, cockpit bleu) : aucun sprite externe requis.
- Affichage : fenêtre 1280×720, stretch `canvas_items`, aspect `expand`,
  orientation paysage pour mobile, ciel via `default_clear_color`.

## Et ensuite

- Remplacer les polygones par un sprite pixel-art Aseprite.
- Ajouter des boutons tactiles à l'écran (mêmes actions `move_*`).
- Réintroduire le modèle de vol semi-réaliste (portance/décrochage) en mode optionnel.
