# Neon Hop

Petit jeu web 2D **one-button** fait avec **Godot 4 (GDScript)** : tu appuies (clic / tactile / espace) pour sauter par-dessus des obstacles qui defilent. Le score augmente avec la distance, la vitesse augmente progressivement.

Objectif : un jeu **minimal mais poli**, monetise uniquement en **publicite**, publiable sur **CrazyGames, Poki et itch.io** — sans achat d'utilisateurs, donc faisable en solo.

## Monetisation (pub integree)

| Format | Ou | Pourquoi |
| --- | --- | --- |
| **Rewarded video** | Bouton « Video pour continuer » apres un game over | Le format le plus rentable ; le joueur accepte volontairement |
| **Interstitiel (midgame)** | Toutes les 3 parties | Bon compromis revenus / irritation |
| **Banniere** | Affichee en permanence | Faible rendement, mais cumulatif |

Le pont SDK est dans scripts/ads.gd (autoload Ads) : il appelle le SDK CrazyGames en export web via JavaScriptBridge, et simule les pubs dans l'editeur (mode mock) pour tester sans build.

Ordres de grandeur 2026 (portails web) : CrazyGames ~60 % de part pub avec bonus d'exclusivite, Poki 50/50 si le trafic vient du portail, ~1 a 15 $ pour 1 000 parties selon les jeux. Un petit jeu solo rapporte typiquement quelques dizaines a quelques centaines d'euros par mois ; un hit change la donne.

## Lancer le projet

1. Installer **Godot 4.3+** (stdlib, pas .NET).
2. Cloner ce repo, ouvrir le dossier neon-hop/ comme projet Godot.
3. Lancer la scene principale (scenes/main.tscn) : le mode mock simule les pubs.

## Export web (HTML5)

- Fichier > Exporter (ou godot --headless --export-release "Web" build/web/index.html) avec le preset Web fourni.
- Le SDK CrazyGames s'active automatiquement dans le build web (window.CrazyGames), a charger dans le HTML du portail lors de la soumission.

## Publier

1. **CrazyGames** (compte dev, upload du zip HTML5, SDK requis) — 50M+ joueurs/mois.
2. **Poki** (SDK requis pour la monetisation).
3. **itch.io** en parallele, version premium payante en option (commission 10 % ou 0 % au choix).

## Structure

```
neon-hop/
  project.godot        # config Godot 4.3, autoload Ads, viewport 540x960
  export_presets.cfg   # preset d'export Web (HTML5)
  scenes/main.tscn     # scene principale (joueur, sol, HUD)
  scripts/
    main.gd            # boucle de jeu, spawn des obstacles, score, game over
    player.gd          # saut one-button (clic/toucher/espace), gravite
    hud.gd             # menu, game over, score, record
    ads.gd             # pont SDK CrazyGames + mode mock editeur
    save.gd            # record sauvegarde (user://)
```

## Roadmap

Voir les issues du repo (MVP -> UI -> SDK pub -> polish -> export -> soumission portails -> equilibrage).

## Legal (France)

- Auto-entreprise des le premier euro encaisse ; revenus pub a declarer (vente de services numeriques).
- Les plateformes (CrazyGames, itch.io en mode « collected ») gerent souvent la TVA pour toi.
