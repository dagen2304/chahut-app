# Serveur Chahut

Petit serveur temps réel pour le mode en ligne. Le téléphone de l'hôte fait tourner la partie ; ce serveur garde seulement les salles (code à 4 lettres) et relaie les messages entre l'hôte et les invités. Il ne stocke rien sur disque.

- WebSocket : `/ws`
- Santé : `/health` (renvoie `{"ok":true,"rooms":N}`)
- Port : `PORT`, 8080 par défaut

## Déployer sur Dokploy

1. **Créer l'application** : dans un projet Dokploy, *Create Service → Application*.
2. **Source** : fournisseur GitHub, dépôt `dagen2304/chahut-app`, branche `main`.
3. **Build** : type *Dockerfile*, chemin de build (*Build Path*) `/server`, fichier `Dockerfile`.
4. **Domaine** : onglet *Domains*, ajoute par exemple `chahut.tondomaine.fr`, port du conteneur `8080`, HTTPS activé (Let's Encrypt). Traefik gère les WebSockets sans réglage particulier.
5. **Déployer**, puis vérifie `https://chahut.tondomaine.fr/health`.
6. **Brancher l'app** : dans GitHub, *Settings → Secrets and variables → Actions → Variables*, crée la variable `CHAHUT_SERVER` avec la valeur `chahut.tondomaine.fr`, puis relance le workflow CI. L'APK produit connaîtra le serveur. Sans ça, chaque joueur peut aussi saisir l'adresse dans l'app (*Jouer en ligne → Serveur → Modifier*).

Active le redéploiement automatique (*Autodeploy*) si tu veux que chaque push sur `main` mette le serveur à jour.

L'app exige une connexion chiffrée (`wss://`) : garde le HTTPS activé sur le domaine.

## Développer

```bash
cd server
npm install
npm test        # 11 tests : salles, relais, reconnexions, expulsion, nettoyage
npm start       # écoute sur le port 8080
```

## Protocole

Chaque message est un objet JSON avec un champ `t`.

| Sens | Message | Rôle |
| --- | --- | --- |
| client → serveur | `host` (`name`, `clientId`, `code?`, `token?`) | créer une salle, ou la reprendre avec le jeton |
| client → serveur | `join` (`code`, `name`, `clientId`) | rejoindre ou revenir dans une salle |
| invité → serveur | `to_host` (`data`), `leave` | parler à l'hôte, partir |
| hôte → serveur | `broadcast` (`data`), `to_guest`, `kick`, `close` | état de la table, message privé, expulsion, fin |
| serveur → hôte | `hosted`, `guest_join`, `guest_left`, `from_guest` | |
| serveur → invité | `joined`, `from_host`, `host_away`, `host_back`, `kicked`, `room_closed` | |

Limites : 24 invités par salle, messages de 32 Ko au plus, 30 messages par seconde et par client. Une salle disparaît si l'hôte reste absent 15 minutes ou si rien ne s'y passe pendant 6 heures.
