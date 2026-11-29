<p align="center"><img src="docs/img/logo.png" alt="Atlas Noir — Cartographie des profondeurs" width="520"></p>

<h1 align="center">Atlas Noir</h1>
<p align="center"><em>Créez, explorez, survivez.</em></p>

<p align="center">
<img alt="Version" src="https://img.shields.io/github/v/release/Nydaunvan/Dungeon-Generator?include_prereleases&label=version">
<img alt="Moteur" src="https://img.shields.io/badge/Godot-4.7-478cbf">
<img alt="Plateformes" src="https://img.shields.io/badge/Windows%20%7C%20Linux-ex%C3%A9cutable-444">
<img alt="Langues" src="https://img.shields.io/badge/langues-fran%C3%A7ais%20%7C%20English-8a6d3b">
</p>

**Atlas Noir** est un jeu de donjon en vue subjective et en 3D, au pas à pas. On y mène un groupe de quatre héros dans des labyrinthes de couloirs et de salles, générés au hasard ou dessinés soi-même : on explore, on résout des énigmes, on combat au tour par tour, on récupère du butin et on descend toujours plus profond. Chaque descente écrit une nouvelle carte.

C'est un jeu à part entière, écrit en GDScript avec [Godot 4.7](https://godotengine.org/), pour Windows et Linux. Il se joue hors ligne ; un mode en ligne facultatif ajoute les défis classés et le partage de donjons.

<p align="center"><img src="docs/img/accueil.jpg" alt="Écran d'accueil d'Atlas Noir" width="92%"></p>

**▶ Télécharger la dernière version : [Releases](https://github.com/Nydaunvan/Dungeon-Generator/releases)** (installateur Windows, archive Windows ou Linux). Le jeu se met ensuite à jour tout seul : il ne télécharge que les fichiers modifiés.

## Le Donjon d'Origine : « Les Sept Sceaux d'Atlas Noir »

La démonstration officielle du jeu : sept niveaux **écrits à la main et toujours identiques**, à l'inverse des donjons aléatoires, dessinés comme eux en couloirs étroits et petites salles. Chaque niveau a son thème, sa salle de boss et son lot de mécanismes ; chaque boss porte la clé de l'arche qui mène au niveau suivant, et le septième ouvre sur la victoire. Le groupe de départ réunit Thane (guerrier), Sylve (druide), Mira (prêtre) et Zael (mage).

| Niveau | Nom | Thème | Gardien |
|---|---|---|---|
| 1 | Les Caves Supérieures | pierre | Roi Sous les Pierres |
| 2 | La Crypte Profonde | humide | Mère des Vers |
| 3 | Les Ruines Oubliées | ruines | Matriarche des Sutures |
| 4 | Le Temple des Murmures | temple | Abbé des Mille Plaies |
| 5 | Les Galeries de Givre | glace | Bourreau de Cendre |
| 6 | La Forge de Cendre | lave | Dieu-Cerf Écorché |
| 7 | Le Sanctuaire d'Atlas Noir | gothique | Paladin Renversé |

Il présente tout le jeu : tous les pièges, toutes les énigmes, les salles à style, le marchand ambulant, des équipements de chaque rareté (jusqu'au mythique) et des monstres de groupe, enragés ou porteurs de statuts.

<p align="center"><img src="docs/img/niveau-3.jpg" alt="Niveau 3 : les ruines oubliées" width="48%"> <img src="docs/img/niveau-4.jpg" alt="Niveau 4 : le temple des murmures" width="48%"></p>
<p align="center"><img src="docs/img/niveau-5.jpg" alt="Niveau 5 : les galeries de givre" width="48%"> <img src="docs/img/niveau-7.jpg" alt="Niveau 7 : la bibliothèque du sanctuaire" width="48%"></p>

## Ce que contient le jeu

### Explorer
- **Exploration 3D** au pas à pas : couloirs, salles, portes à clé, herses, escaliers, niches, torches, fontaines et carte du niveau qui se dévoile.
- **Sept thèmes** de donjon, chacun avec ses matériaux, sa lumière et son ambiance : pierre, terre, humide, ruines, temple, glace, lave (« Forges du monde brisé ») et **gothique** (ogives, nervures, candélabres de fer forgé, autels).
- **Salles à style** : bibliothèque, armurerie, cellier, autel, ruine, salle commune, salle humide, trésor, repaire, marché.
- **Pièges** (pointes d'acier, fléchettes, vapeur toxique, fosse béante, rune de flammes) qu'on franchit, désamorce ou contourne selon les talents du groupe.
- **Hache pendulaire** : un couloir barré par une grande hache à double tranchant, qu'un levier voisin arrête.

### Résoudre des énigmes
Des mécanismes facultatifs, toujours récompensés (or, XP, souvent un coffre caché) : combinaisons de **leviers et de vannes** colorés, **braseros** à allumer dans l'ordre, **dalles à runes**, **cloches**, **statues**, **livres-clés**, **autels et balance d'offrande**, **mur fissuré** à faire céder, **prisonnier** à libérer, **fosse** à franchir. Des plaques d'indice guident le joueur, et le journal range les énigmes dans leur propre onglet.

### Combattre
- **Combat au tour par tour** avec jauges d'initiative, sorts aux effets 3D propres à chaque école, statuts (poison, brûlure, gel, sommeil, étourdissement…), résistances par école et monstres de groupe.
- **Rage** des monstres sous un seuil de points de vie, **instinct** qui prévient d'une attaque puissante, **techniques ultimes** des classes évoluées.
- **Bestiaire Atlas Noir** : monstres et boss illustrés en cinq poses (repos, deux attaques, coup reçu, mort), avec leurs statuts, leurs résistances et leur palier de difficulté. Sept boss, du Roi Sous les Pierres au Paladin Renversé.
- **Difficultés** Facile, Normale, Difficile et Hardcore ; en Normal, les monstres montent en puissance avec la profondeur.

<p align="center"><img src="docs/img/combat-boss.jpg" alt="Combat contre un boss" width="48%"> <img src="docs/img/combat.jpg" alt="Combat contre un monstre" width="48%"></p>

### Faire grandir son groupe
- **Quatre héros** parmi sept classes de base (Guerrier, Archer, Roublard, Mage, Prêtre, Barde, Druide) ; chacune évolue au niveau 5 en deux voies, soit 21 classes et plus de 80 sorts.
- **Arbre de talents**, caractéristiques, sacs, équipement par emplacement et forge.
- **Compétences vivantes** : affinité, tempérament, souvenirs et humeur des héros, évolutions choisies, accords entre compagnons et geste signature des liens les plus forts.
- **Raretés** : commun, inhabituel, rare, épique, légendaire et mythique, avec des capacités propres (critique, esquive, vol de vie, renvoi, exécution…). Les boss laissent le meilleur butin.
- **Marchands itinérants** et village (forge, Maître des Talents, boutique).

### Jouer à sa façon
- **Nouvelle Expédition** : un donjon aléatoire sur mesure (taille de 13×11 à 60×60, jusqu'à 8 niveaux, difficulté, choix des classes et des portraits) avec jusqu'à deux des douze **modificateurs** d'expédition (Horde rapide, Nid de monstres, Sans repos, Brouillard épais, Héros solitaire, Brutes, Meute enragée…). Une graine permet de rejouer exactement le même donjon.
- **Donjon d'Origine** : la démonstration en sept niveaux ci-dessus.
- **Éditeur de donjon** intégré : un atelier complet pour créer ses niveaux, ses monstres, ses classes et ses sorts (avec leur effet visuel), poser et régler tous les mécanismes, puis partager ses créations.
- **Archives** : sauvegardes en emplacements, export et import de fichiers.

### En ligne (facultatif)
Le jeu reste entièrement jouable hors ligne. Avec un compte, on peut partager ses donjons par code, relever les **défis** (graine de la semaine, Hardcore du mois), jouer des **parties classées vérifiées** (chaque partie est rejouée côté serveur), gagner des badges, des titres et des cadres cosmétiques, discuter avec les autres joueurs et tenir une liste d'amis.

## Graphismes et son
- Rendu Forward+ (Vulkan) avec repli automatique sur le moteur de compatibilité OpenGL. Quatre niveaux de qualité (Faible, Moyen, Élevé, Ultra) et un réglage Auto qui s'adapte à la machine. Les effets (occlusion ambiante, reflets, relief, brouillard volumétrique, étalonnage) se règlent un par un dans **⚙ Paramètres › Graphismes**. F3 affiche les images par seconde, la mémoire et les appels de dessin.
- Matériaux réalistes (PBR) pour les murs, les sols et les accessoires, portes et escaliers 3D propres à chaque thème, herses en fer forgé, mur fissuré en ultra haute définition, modèles de salle en plusieurs niveaux de détail.
- Musiques, ambiances et sons propres à chaque piège, sort et monstre.
- Les captures de ce document sont rendues en GL Compatibility.

## Commandes
Au clavier (touches physiques, libellés AZERTY) : ↑/Z avancer, ↓/S reculer, Q/D pas de côté, ←/A et →/E tourner ; F ou clic pour agir (coffres, leviers). Tout est réassignable dans les paramètres, et des boutons à l'écran permettent le jeu tactile. Le jeu est disponible en **français et en anglais**, avec un guide du jeu et un tutoriel de création intégrés.

## Lancer depuis les sources
1. Cloner le dépôt : `git clone https://github.com/Nydaunvan/Dungeon-Generator.git`
2. Ouvrir `project.godot` dans [Godot 4.7](https://godotengine.org/) et lancer le projet (F5).

## Pour les développeurs
Structure du code, vérifications automatiques, fabrication du Donjon d'Origine (`tools/origin`), publication des versions, partie en ligne et rejeu vérifié : voir la [documentation technique](docs/TECHNIQUE.md). Le journal des modifications est dans `data/changelog.json` (affiché dans le jeu) et la [présentation pour les joueurs](docs/PRESENTATION_JOUEURS.md) résume le jeu sans jargon.

### Organisation du dépôt
| Dossier | Contenu |
|---|---|
| `scripts/` | Le code du jeu (GDScript) : règles, donjon 3D, interface, services et éditeur de donjon. |
| `scenes/` | Les scènes Godot du jeu. |
| `data/` | Les données du jeu : configuration, textes, réglages graphiques, journal des versions. |
| `assets/` | Les ressources utilisées par le jeu : images, textures, sons, musiques, polices. |
| `assets_src/` | Les images sources, d'origine, dont sont tirées certaines ressources ; le jeu ne les charge pas. |
| `supabase/` | Le schéma de la base de données de la partie en ligne. |
| `tools/` | Les outils de développement : vérifications, captures, génération de ressources, préparation des publications. |
| `installer/` | L'installateur Windows et l'entrée de menu Linux. |
| `.github/` | La publication automatique des versions. |
| `docs/` | La documentation technique et les images du README. |
| `monster-studio/` | Monster Studio, logiciel indépendant (ci-dessous). |

Le détail des sous-dossiers est dans la [documentation technique](docs/TECHNIQUE.md#sous-dossiers). La branche `migration/donnees` est la branche de développement : les versions sont publiées depuis elle.

## Monster Studio
Logiciel indépendant du jeu (dossier `monster-studio/`, projet Godot séparé) : importe vos monstres 2D, les transforme en 3D avec une IA locale (TripoSR par défaut), pose un squelette, anime (repos, marche, attaque, coup reçu, mort) et exporte en `.glb`. Voir `monster-studio/README.md`.

---
<p align="center"><em>Atlas Noir — Cartographie des profondeurs. Made by Claude &amp; Nydaunvan.</em></p>
