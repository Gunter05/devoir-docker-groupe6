# Portail du campus – Docker Compose (Groupe 6)

Devoir pratique INGE 4 SRT – Virtualisation, conteneurs et cloud.

## Groupe et membres

| Membre | Lot | Responsabilité |
|---|---|---|
| BITOUKOA Ousmane Lamé | Lot 1 | Image du portail, réseaux, schéma, tests A et C |
| TSOFACK *(prénom à compléter)* | Lot 2 | Reverse proxy, tests B et D |
| TSALA *(prénom à compléter)* | Lot 3 | Base de données, persistance, tests E et F |

## Architecture

```mermaid
flowchart LR
    H["Poste hôte<br/>127.0.0.1:8080"] --> G["gateway<br/>(Nginx)"]
    G -- web_net --> A["web-a"]
    G -- web_net --> B["web-b"]
    G -- admin_net --> AD["adminer"]
    AD -- data_net --> DB[("db<br/>MariaDB")]
    DB --- V[("volume db_data")]
```

*Figure 1 – Seul `gateway` publie un port. `adminer` est le seul service qui partage un réseau avec `db`.*

| Réseau | Services connectés |
|---|---|
| `web_net` | gateway, web-a, web-b |
| `admin_net` | gateway, adminer |
| `data_net` | adminer, db |

> **TODO lot 1** : remplacer ou compléter ce schéma si le déploiement final diffère.

## Démarrage

```bash
git clone <url-du-depot>
cd <dossier-du-depot>
cp .env.example .env          # puis modifier les mots de passe
docker compose config
docker compose build web-a
docker compose up -d
docker compose ps
docker compose exec gateway nginx -t
```

Adresses :

| Adresse | Résultat attendu |
|---|---|
| http://localhost:8080/ | Page « Portail du campus », en-tête `X-Served-By: web-a` ou `web-b` |
| http://db.localhost:8080/ | Écran de connexion d'Adminer (serveur : `db`) |
| http://localhost:8080/sante | Code 200 et texte `OK` |

Si `db.localhost` ne s'ouvre pas, l'associer à `127.0.0.1` dans le fichier `hosts`, ou tester avec :
`curl -i -H 'Host: db.localhost' http://127.0.0.1:8080/`

## Preuves des tests

### Test A – Construction et accès *(lot 1)*
- Commandes :
- Résultat observé :
- Ce que le test prouve :

### Test B – Répartition *(lot 2)*
- Commandes :
- Résultat observé :
- Ce que le test prouve :

### Test C – Réseaux et ports *(lot 1)*
- Commandes :
- Résultat observé :
- Ce que le test prouve :

### Test D – Panne d'un serveur web *(lot 2)*
- Commandes :
- Résultat observé :
- Ce que le test prouve :

### Test E – Panne de la base *(lot 3)*
- Commandes :
- Résultat observé :
- Ce que le test prouve :

### Test F – Persistance *(lot 3)*
- Commandes :
- Résultat observé :
- Ce que le test prouve :
- Effet de `docker compose down -v` sur le volume `db_data` :

## Limites et risques

### Que se passe-t-il si `gateway` ou le poste hôte s'arrête ? *(lot 2)*
*À rédiger.*

### Modification proposée pour réduire un risque *(lot 2)*
*À rédiger.*

## Problème rencontré *(lot 3, avec l'apport de chacun)*
- Problème :
- Commande qui a aidé à le comprendre :
- Solution :
