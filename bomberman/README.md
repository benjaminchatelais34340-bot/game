# Bombes du Village

Jeu mobile (iOS / Android) façon **Bomberman**, en 2D pixel art vu de dessus, développé avec **Godot 4.x**.

Des petites bombes noires parcourent l'arène avec une mèche allumée : **pousses-les à droite,
à gauche, en haut ou en bas** (en marchant dessus) pour les éloigner, sinon elles explosent.
Si une explosion te touche, tu perds un point de vie (tu en as 3). Pose tes propres bombes
(bouton BOMBE) pour détruire les caisses, récupérer des bonus (bombe +, portée +, vitesse +)
et éliminer les bombes ennemies. Élimine toutes les bombes pour passer au niveau suivant.

## Lancer le jeu

1. Ouvrir le dossier `bomberman/` dans **Godot 4.3+**.
2. Appuyer sur **F5**.

## Contrôles

- **Mobile** : joystick virtuel en bas à gauche pour déplacer le personnage, gros bouton
  **BOMBE** en bas à droite pour poser une bombe.
- **Clavier** (test sur PC) : flèches ou ZQSD/WASD pour se déplacer, **Espace** pour poser une bombe.

## Export mobile

- **Android** : preset d'export Android (SDK + keystore), `Projet > Exporter > Android`.
- **iOS** : export via Xcode sur macOS (`Projet > Exporter > iOS`).

## Structure

```
bomberman/
├── project.godot
├── scenes/main.tscn
└── scripts/
    ├── main.gd          # boucle de jeu, clavier, écrans de fin
    ├── state.gd         # autoload G : score, vies, niveau, bonus
    ├── arena.gd         # grille, caisses, bombes, explosions, bonus
    ├── player.gd        # déplacement case par case, poussée des bombes
    ├── enemy.gd         # bombes ennemies : mèche, déplacement, poussée
    ├── controls.gd      # joystick tactile + bouton bombe
    ├── hud.gd           # score, vies, niveau, bonus
    └── pixel_factory.gd # textures pixel art générées en code
```
