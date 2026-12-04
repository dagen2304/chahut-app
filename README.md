# Chahut

Le jeu de soirée pour adultes, sur un seul téléphone qu'on se passe. Flutter, pour Android et iPhone.

## Ce qu'il y a dedans

- **Deux façons de jouer** : sur un seul téléphone qu'on se passe, ou **en ligne, chacun son téléphone** (l'hôte crée la partie, les autres la rejoignent avec un code à 4 lettres).
- **12 packs, 611 cartes**, toutes originales et ancrées au Cameroun (Douala, Yaoundé, le village, le kongossa, le bolo, la tontine… et les expressions qui vont avec) : Apéro, Sans filet, Kongossa, Confidences, Tu préfères, Tribunal, Chrono, Afterwork, Duo, et trois packs réservés aux adultes, **Piment** (sexy, sans tabou), **Brûlant** (cru et explicite) et **Duo coquin** (défis intimes à deux, plus de 80 cartes), protégés par une confirmation 18+.
- **L'accueil, c'est le choix du mode** : 7 modes qui règlent packs, intensité et types de cartes (Entre amis, En couple, Couple coquin 18+, Soirée coquine 18+, Brise-glace, Afterwork, Sur mesure). Un geste et la première carte s'affiche. Les modes couple retirent les cartes qui n'ont pas de sens à deux (votes, Tribunal, Yeux fermés).
- **Une couleur par type de carte**, en plein écran : vert pour les classiques, jaune pour les règles, bordeaux pour le 18+, vermillon pour les mini-jeux. On touche l'écran pour passer à la suivante.
- **Pause et réglages en jeu** : pénalités, intensité, Bombe, règles durables et contact physique se changent sans quitter la partie.
- **Écran d'âge au premier lancement**, puis une seconde confirmation avant chaque contenu 18+.
- **Défis physiques 18+** (bisous, slows, massages…) désactivés par défaut : on les active dans les réglages, et chaque carte rappelle que chacun peut refuser sans pénalité.
- **11 types de cartes** : « Je n'ai jamais », Vote, Défi, Duel, Catégorie, Yeux fermés, Question, Règle durable, Tu préfères (A/B), Tribunal et Chrono (avec minuteur).
- **Mini-jeu Bombe** : un thème, on se passe le téléphone, la mèche dure entre 10 et 40 secondes et personne ne sait combien.
- **Trois modes de pénalité** : gorgées, squats ou points. Toutes les cartes s'accordent (« le perdant boit 2 gorgées », « fais 2 squats », « prends 2 points »).
- **Trois intensités** : Tranquille, Ça chauffe, Sans limite. Chaque carte a un niveau de 1 à 3.
- **Gages de la soirée** : on touche le prénom d'un joueur sous la carte à chaque gage ; l'écran de fin montre qui en a le plus, et le résumé se copie pour le groupe.
- **Ordre de passage**, **groupes enregistrés** et **cartes perso** (avec aperçu en couleur), sauvegardés sur le téléphone.

## Le mode en ligne

- L'hôte touche **En ligne → Créer la partie**, montre le code, choisit le mode dans le salon et lance. Les autres touchent **Rejoindre** et tapent le code. On peut aussi ajouter des joueurs sans téléphone : ils apparaissent dans les cartes mais ne votent pas.
- Chaque téléphone affiche la carte. Pour les cartes **Vote, Tribunal, Tu préfères, Yeux fermés et Je n'ai jamais**, chacun répond en secret sur son téléphone ; le résultat s'affiche quand tout le monde a répondu (ou quand l'hôte révèle) et les pénalités sont comptées automatiquement.
- La **Bombe** passe réellement d'un téléphone à l'autre.
- Le téléphone de l'hôte fait tourner la partie. Le serveur (dossier [`server/`](server/README.md)) ne fait que relayer les messages ; il se déploie en quelques minutes sur Dokploy.
- Coupure réseau : chaque téléphone se reconnecte tout seul et retrouve sa place.

## Installer l'app sur Android

Chaque push sur `main` déclenche GitHub Actions : tests du serveur, analyse et tests de l'app, puis construction de l'APK.

Quand tout passe (après un push sur `main` ou un lancement manuel du workflow), l'APK est publié dans la release **apk-latest** : page **Releases** du dépôt → `chahut.apk`. Ouvre-le sur ton téléphone (autorise l'installation depuis cette source). Il est aussi disponible dans l'onglet **Actions**, section **Artifacts** de chaque exécution.

L'APK est signé avec la clé de débogage : parfait pour jouer entre amis, pas pour le Play Store (voir plus bas).

## iPhone

Apple n'autorise l'installation qu'avec une signature. Deux options :

- **Avec un Mac** : `bash tool/setup_platforms.sh`, puis ouvre `ios/Runner.xcworkspace` dans Xcode, choisis ton équipe (un compte Apple gratuit suffit pour ton propre iPhone) et lance sur l'appareil.
- **Sans Mac** : un compte Apple Developer (99 $/an) et une distribution TestFlight, à brancher dans la CI.

Le workflow CI peut vérifier que le projet iOS compile : **Actions → CI → Run workflow** et coche « Construire aussi pour iOS ».

## Développer

```bash
# Flutter stable installé
bash tool/setup_platforms.sh   # crée android/ et ios/ si besoin, applique nom et icônes
flutter pub get
flutter test
flutter run
```

Au premier passage de la CI sur `main`, les dossiers `android/` et `ios/` générés sont enregistrés automatiquement dans le dépôt.

### Structure

```
lib/
  game/models.dart        modèles purs (cartes, packs, réglages, mots de pénalité)
  game/engine.dart        moteur : paquet, intensité, règles durables, Bombe, scores
  online/                 connexion, sessions hôte et invité, état partagé, calcul des votes
  state/app_state.dart    état de l'app et sauvegarde locale
  screens/                accueil, joueurs, packs, réglages, jeu, fin, mes cartes
  widgets/common.dart     boutons, avatars, panneaux, interrupteurs
  theme.dart              palette et typographies
assets/packs/*.json       les cartes
assets/fonts/             Manrope et DM Sans (licence OFL)
server/                   serveur temps réel Node.js + Dockerfile (voir server/README.md)
tool/                     script de génération des plateformes, icônes
test/                     tests du moteur et parcours complet
```

### Ajouter ou modifier des cartes

Chaque pack est un fichier JSON dans `assets/packs/`. Une carte s'écrit `[type, texte, niveau, options]` :

```json
["d", "{p1}, imite {p2} au réveil. Refus : {T} {2}.", 1]
["r", "Interdit de dire « oui ». Celui qui craque {B} {1}.", 1, {"d": 8, "e": "Fin de la règle."}]
["p", "Tu préfères…", 2, {"a": "Option A", "b": "Option B"}]
["k", "{p1}, cite 6 pays en « M ».", 1, {"s": 20}]
```

| Jeton | Devient |
| --- | --- |
| `{p1}` `{p2}` `{p3}` | des joueurs tirés au hasard (les moins sollicités d'abord) |
| `{B}` | boit / fait / prend |
| `{T}` | bois / fais / prends (à l'impératif) |
| `{BP}` | boivent / font / prennent |
| `{BV}` | buvez / faites / prenez |
| `{1}` à `{5}` | « 2 gorgées », « 2 squats », « 2 points »… |

Une carte avec contact physique porte `"x": 1` dans ses options : elle n'est tirée que si l'hôte a activé les défis physiques.

Les tests vérifient que chaque carte n'utilise que ces jetons.

## Publier sur les stores

- **Play Store** : crée une clé de signature, ajoute-la en secret GitHub et un `key.properties` (jamais commité) ; construis un `appbundle`.
- **App Store** : compte Apple Developer, certificats et profils, puis TestFlight.

