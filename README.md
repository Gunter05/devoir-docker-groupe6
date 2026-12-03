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
  ```bash
  docker compose stop db
  docker compose ps -a
  curl -i http://localhost:8080/sante
  curl -i http://localhost:8080/
  docker compose start db
  docker compose ps
  ```
- Résultat observé : après `stop db`, `db` passe en `Exited (0)` et les 4 autres services restent `Up`. `/sante` répond `200 OK` avec le texte `OK`. La page du portail répond `200 OK` (en-tête `X-Served-By: web-a`). Dans Adminer, la connexion échoue avec le message : `php_network_getaddresses: getaddrinfo failed: Temporary failure in name resolution`. Après `start db`, `db` redevient `healthy` et Adminer se reconnecte, sans redémarrage de `adminer`.
- Ce que le test prouve : la panne de la base est isolée. `gateway`, `web-a` et `web-b` ne dépendent pas de `db` et n'ont aucun réseau en commun avec elle. Seul `adminer` est touché. L'erreur de résolution de nom montre que le nom `db` disparaît du DNS interne de Docker quand le conteneur est arrêté.


### Test F – Persistance *(lot 3)*
- Commandes :
  ```bash
  docker compose exec -T db sh -c 'mariadb -u"$MARIADB_USER" -p"$MARIADB_PASSWORD" "$MARIADB_DATABASE"' <<'EOF'
  CREATE TABLE verification (id INT AUTO_INCREMENT PRIMARY KEY, message VARCHAR(50));
  INSERT INTO verification (message) VALUES ('Groupe 6');
  SELECT * FROM verification;
  EOF
  docker compose down
  docker volume ls | grep db_data
  docker compose up -d
  docker compose exec -T db sh -c 'mariadb -u"$MARIADB_USER" -p"$MARIADB_PASSWORD" "$MARIADB_DATABASE" -e "SELECT * FROM verification;"'
  ```
- Résultat observé : avant `down`, le `SELECT` renvoie `1 | Groupe 6`. Après `down`, tous les conteneurs et les réseaux sont supprimés, mais le volume `portail-campus_db_data` reste dans `docker volume ls`. Après `up -d`, le `SELECT` renvoie de nouveau `1 | Groupe 6`.
- Ce que le test prouve : les données sont dans le volume nommé `db_data`, pas dans le conteneur. Supprimer et recréer les conteneurs ne les efface pas.
- Effet de `docker compose down -v` sur le volume `db_data` : l'option `-v` supprime aussi les volumes nommés du projet. Après `down -v` puis `up -d`, Adminer affiche « Aucune table » dans la base `campus` : MariaDB a recréé une base vide à partir du `.env`. À éviter en production, car toutes les données sont perdues.
## Limites et risques

### Que se passe-t-il si `gateway` ou le poste hôte s'arrête ? *(lot 2)*
*À rédiger.*

### Modification proposée pour réduire un risque *(lot 2)*
*À rédiger.*

## Problème rencontré *(lot 3, avec l'apport de chacun)*
- Problème : pour valider le fichier Compose, la commande `sudo docker compose config` a répondu `docker: unknown command: docker compose`. Docker était installé, mais pas le plugin Compose v2. Aucune commande `docker compose` (`config`, `up`, `ps`, `exec`) ne pouvait fonctionner, donc la pile ne pouvait pas démarrer.
- Commande qui a aidé à le comprendre : le message d'erreur lui-même, qui renvoie vers `docker --help`, puis `docker compose version`. Cette dernière commande vérifie que le plugin est présent : elle échoue s'il manque et affiche sa version une fois installé.
- Solution :
  ```bash
  sudo apt update
  sudo apt install docker-compose-v2 -y
  docker compose version
  ```
  Résultat : `Docker Compose version 2.40.3+ds1-0ubuntu1~25.10.1`. Ensuite, `docker compose config`, `up -d` et `ps` fonctionnent. Il ne faut pas installer le paquet `docker-compose` (avec un tiret) : c'est l'ancienne version 1, obsolète et qui ne se lance pas avec la même syntaxe.

