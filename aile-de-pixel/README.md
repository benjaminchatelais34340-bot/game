# Aile de Pixel — Prototype jouable (Godot 4)

Prototype du chapitre 1 : vol libre + atterrissage précis sur une piste.

## Lancer le jeu

1. Installer [Godot 4.2+](https://godotengine.org) (version standard, pas .NET nécessaire).
2. `Importer` → sélectionner le dossier `aile-de-pixel` (le fichier `project.godot`).
3. Appuyer sur **F5** : le niveau démarre.

## Contrôles

| Touche | Action |
|---|---|
| **W / ↑** | cabrer |
| **S / ↓** | piquer |
| **Espace / Entrée** | gaz (maintenir) |
| **R** | recommencer le niveau |

## Objectif

L'avion part en vol vers la droite. Atterrissez sur la piste grise (bande claire à droite) :
- vitesse verticale douce et fuselage aligné avec la piste → jusqu'à **3 étoiles** ;
- trop dur, trop incliné, ou hors piste → crash.

## Architecture

- `scripts/flight_model.gd` : **attaché au nœud `Plane` (RigidBody2D)**. Le modèle physique complet (portance en v², angle d'attaque, décrochage avec avertissement, traînée, poussée). `_integrate_forces()` n'est appelé que sur le corps rigide lui-même : ne pas déplacer ce script sur un nœud enfant. Toutes les constantes sont réglables dans l'inspecteur.
- `scripts/level_controller.gd` : scoring d'atterrissage, crash, redémarrage.
- `autoload/event_bus.gd` + `autoload/game_state.gd` : signaux globaux et registre des touches (les contrôles tactiles pourront simuler les mêmes actions avec `Input.action_press()`).
- Vue 640×360, filtrage Nearest (pixel-art net), renderer Mobile (GLES3, adapté Android).

## Prochaines étapes suggérées

1. **Tunez la physique** : sélectionnez le nœud `Plane` dans l'inspecteur et jouez sur `cl_max`, `thrust_max`, `stall_aoa_deg` en vol.
2. Remplacez les polygones de test par des sprites Aseprite 48×24 (avion) et une TileMap 16×16 (terrain).
3. Dupliquer `level.tscn` en `level_02.tscn` : collines, piste plus courte.
4. Ajouter les boutons tactiles (`TouchScreenButton`) mappés sur les mêmes actions.
5. Ajouter la sauvegarde des étoiles (`ConfigFile`) dans `GameState`.
