# Chahut.

Le jeu de soirée pour adultes, sur un seul téléphone qu'on se passe. Flutter, pour Android et iPhone.

## Ce qu'il y a dedans

- **10 packs, 400 cartes**, toutes originales : Apéro, Sans filet, Commérages, Confidences, Tu préfères, Tribunal, Chrono, Afterwork, Duo et Piment (18+, avec confirmation).
- **11 types de cartes** : « Je n'ai jamais », Vote, Défi, Duel, Catégorie, Yeux fermés, Question, Règle durable, Tu préfères (A/B), Tribunal et Chrono (avec minuteur).
- **Mini-jeu Bombe** : un thème, on se passe le téléphone, la mèche dure entre 10 et 40 secondes et personne ne sait combien.
- **Trois modes de pénalité** : gorgées, squats ou points. Toutes les cartes s'accordent (« le perdant boit 2 gorgées », « fais 2 squats », « prends 2 points »).
- **Curseur d'intensité** : Tranquille, Ça chauffe, Sans limite. Chaque carte a un niveau de 1 à 3.
- **Score de la soirée** : on touche l'avatar d'un joueur sous la carte à chaque pénalité ; l'écran de fin désigne le plus chahuté.
- **Groupes enregistrés** et **cartes perso** (avec aperçu), sauvegardés sur le téléphone.

## Installer l'app sur Android

Chaque push sur `main` déclenche GitHub Actions : analyse, tests, puis construction de l'APK.

1. Onglet **Actions** du dépôt → dernière exécution réussie du workflow **CI**.
2. En bas, section **Artifacts** → télécharge `chahut-android` (un zip contenant `app-release.apk`).
3. Envoie l'APK sur ton téléphone et ouvre-le (autorise l'installation depuis cette source).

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
  state/app_state.dart    état de l'app et sauvegarde locale
  screens/                accueil, joueurs, packs, réglages, jeu, fin, mes cartes
  widgets/common.dart     boutons, avatars, panneaux, interrupteurs
  theme.dart              palette et typographies
assets/packs/*.json       les cartes
assets/fonts/             Manrope et DM Sans (licence OFL)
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

Les tests vérifient que chaque carte n'utilise que ces jetons.

## Publier sur les stores

- **Play Store** : crée une clé de signature, ajoute-la en secret GitHub et un `key.properties` (jamais commité) ; construis un `appbundle`.
- **App Store** : compte Apple Developer, certificats et profils, puis TestFlight.

