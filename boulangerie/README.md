# Boulangerie du Village

Jeu mobile (iOS / Android) de gestion en 2D pixel art vu de dessus, développé avec **Godot 4.x**.

Vous achetez une petite boulangerie dans un village. Chaque jour, des villageois entrent
acheter du pain : à vous d'améliorer le four, les machines du fournil, la taille de la
boutique et vos employés avec l'argent récolté.

## Lancer le jeu

1. Ouvrir le dossier `boulangerie/` dans **Godot 4.3+** (`project.godot` à la racine du dossier).
2. Appuyer sur **F5** (ou le bouton Lecture).

## Boucle de jeu

- **Vue village** (extérieur) : cycle jour/nuit, villageois qui se promènent et rendent
  visite aux commerces. Touchez la boulangerie (ou le bouton) pour entrer.
- **Vue intérieure** : les clients font la queue au comptoir, les vendeurs encaissent,
  les boulangers pétrissent et enfournent au fournil.
- **Améliorations** : four à pain, machines, agrandissement, vendeurs, boulangers.
- Fin de journée = bilan, puis jour suivant avec plus de clients.

## Export mobile

- **Android** : installer le preset d'export Android (Android SDK + keystore), puis
  `Projet > Exporter > Android`.
- **iOS** : exporter via Xcode sur macOS (`Projet > Exporter > iOS`).

## Structure

```
boulangerie/
├── project.godot
├── scenes/main.tscn
└── scripts/
    ├── main.gd            # racine : bascule village / intérieur
    ├── game_manager.gd    # autoload : argent, jour, stock, améliorations
    ├── pixel_factory.gd   # textures pixel art générées en code
    ├── village.gd         # vue extérieure, jour/nuit, villageois
    ├── villager.gd
    ├── bakery_interior.gd # boutique + fournil, clients, employés
    ├── customer.gd
    ├── employee.gd
    └── upgrade_panel.gd  # achats d'améliorations
```
