# Aile de Pixel — Prototype jouable (Godot 4)

Prototype du chapitre 1 : vol plané + atterrissage précis sur une piste.

## Lancer le jeu

1. Installer [Godot 4.2+](https://godotengine.org).
2. `Importer` → dossier `aile-de-pixel` (fichier `project.godot`).
3. **F5**. Si un doute : supprimer le dossier `.godot/` puis réimporter.

## Contrôles

| Touche | Action |
|---|---|
| **W / ↑** | cabrer (prendre de la portance) |
| **S / ↓** | piquer |
| **Espace / Entrée** | gaz (maintenir) |
| **R** | recommencer |

**Pilotage** : l'avion part en vol plané. Sans touche, le nez se réaligne tout seul sur la
trajectoire (assistance) et l'avion descend doucement. Tapote **W** pour retrouver de la
portance, maintiens **Espace** pour accélérer. À l'atterrissage : réduit, aligne le fuselage
avec la piste, touche **W** pour arrondir.

## Affichage mobile / résolution

- Fenêtre de test 1280×720, rendu à la **résolution native de l'écran** (stretch `canvas_items`) : textes et formes restent nets, pas d'upscale flou.
- `aspect = expand` : sur téléphone, le jeu remplit l'écran quel que soit le ratio.
- Orientation forcée **paysage** (`handheld/orientation = 0`), adaptée à un jeu de vol latéral.
- Unités de jeu en 640×360 pour garder des proportions pixel-art ; pour zoomer/dézoomer, ajuste la `viewport_width/height` ou le zoom de la `Camera2D`.

## Réglage de la physique

Sélectionne le nœud `Plane` : `cl_max` (portance), `thrust_max`, `cd` (traînée),
`stall_aoa_deg` (décrochage), `assist_strength` (0 = pilotage sec, sans aide).
