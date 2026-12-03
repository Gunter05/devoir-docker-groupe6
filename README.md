# Portail du campus – Docker Compose (Groupe 6)

Devoir pratique INGE 4 SRT – Virtualisation, conteneurs et cloud.

## Groupe et membres

| Membre | Lot | Responsabilité |
|---|---|---|
| BITOUKOA Ousmane Lamé | Lot 1 | Image du portail, réseaux, schéma, tests A et C |
| TSOFACK Sorel | Lot 2 | Reverse proxy, tests B et D |
| TSALA Yannick Bertrand | Lot 3 | Base de données, persistance, tests E et F |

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

## Démarrage

```bash
git clone https://github.com/Gunter05/devoir-docker-groupe6.git
cd devoir-docker-groupe6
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

**Commandes (depuis un clone neuf du dépôt) :**

```bash
git clone https://github.com/Gunter05/devoir-docker-groupe6.git
cd devoir-docker-groupe6
cp .env.example .env
docker compose config
docker compose build web-a
docker compose up -d
docker compose ps
docker compose exec gateway nginx -t
docker compose images web-a web-b
```

**Résultat observé :**

```console
$ docker compose ps
NAME      IMAGE                 COMMAND                  SERVICE   CREATED          STATUS                    PORTS
adminer   adminer:4.8.1         "entrypoint.sh php -…"   adminer   42 minutes ago   Up 42 minutes             8080/tcp
db        mariadb:11.4.4        "docker-entrypoint.s…"   db        42 minutes ago   Up 42 minutes (healthy)   3306/tcp
gateway   nginx:1.27.3-alpine   "/docker-entrypoint.…"   gateway   42 minutes ago   Up 42 minutes             127.0.0.1:8080->80/tcp
web-a     portail-campus:1.0    "/docker-entrypoint.…"   web-a     42 minutes ago   Up 42 minutes             80/tcp
web-b     portail-campus:1.0    "/docker-entrypoint.…"   web-b     42 minutes ago   Up 42 minutes             80/tcp
```

```console
$ docker compose exec -T gateway nginx -t
nginx: the configuration file /etc/nginx/nginx.conf syntax is ok
nginx: configuration file /etc/nginx/nginx.conf test is successful
```

```console
$ curl -i -s http://localhost:8080/ | tr -d '\r' | grep -iE '^(HTTP/|X-Served-By|Content-Type)'
HTTP/1.1 200 OK
Content-Type: text/html
X-Served-By: web-a
```

```console
$ curl -i -s http://localhost:8080/sante
HTTP/1.1 200 OK
Server: nginx/1.27.3
Date: Thu, 03 Dec 2026 23:17:37 GMT
Content-Type: text/plain
Content-Length: 3
Connection: keep-alive

OK
```

```console
$ curl -i -s -H 'Host: db.localhost' http://127.0.0.1:8080/ | head -5
HTTP/1.1 200 OK
Server: nginx/1.27.3
Date: Thu, 03 Dec 2026 23:17:37 GMT
Content-Type: text/html; charset=utf-8
Transfer-Encoding: chunked
```

```console
$ docker compose images web-a web-b
CONTAINER           REPOSITORY          TAG                 PLATFORM            IMAGE ID            SIZE                CREATED
web-a               portail-campus      1.0                 linux/amd64         d6f61cc06525        72MB                21 hours ago
web-b               portail-campus      1.0                 linux/amd64         d6f61cc06525        72MB                21 hours ago
```

```console
$ docker run --rm --entrypoint cat portail-campus:1.0 /usr/share/nginx/html/index.html | grep -E "<h1>|Groupe"
    <h1>Portail du campus</h1>
    <p>Groupe 6</p>
```

```console
$ docker run --rm --entrypoint cat portail-campus:1.0 /etc/nginx/conf.d/default.conf | grep X-Served-By
    add_header X-Served-By $hostname always;
```

**Vérifications automatiques :**

- ✔ En-tête X-Served-By du portail : web-a
- ✔ Services en cours d’exécution : 5
- ✔ État de santé de db : healthy
- ✔ Nombre d’ID d’image distincts pour web-a et web-b : 1
- ✔ http://localhost:8080/ (code HTTP) : 200
- ✔ http://localhost:8080/sante (code HTTP) : 200
- ✔ db.localhost:8080 (code HTTP) : 200

**Ce que le test prouve :** le projet démarre depuis un clone vierge avec les cinq services, MariaDB est en bonne santé et les trois adresses répondent. `web-a` et `web-b` ont le même ID d’image : `portail-campus:1.0` a été construite une fois et utilisée par deux conteneurs, et la page du portail ainsi que sa configuration (en-tête `X-Served-By`) sont bien contenues dans l’image.

### Test B – Répartition *(lot 2)*

**Commandes :**

```bash
for i in $(seq 1 10); do curl -i -s http://localhost:8080/ | grep -i "^X-Served-By"; done
docker compose logs gateway --no-log-prefix --since "<heure de début du test>" | grep "upstream=" | grep -v "/sante"
docker inspect -f '{{.Name}} {{range .NetworkSettings.Networks}}{{.IPAddress}} {{end}}' web-a web-b
```

**Résultat observé :**

```console
$ for i in $(seq 1 10); do curl -i -s http://localhost:8080/ | grep -i "^X-Served-By"; done
X-Served-By: web-a
X-Served-By: web-a
X-Served-By: web-a
X-Served-By: web-a
X-Served-By: web-b
X-Served-By: web-a
X-Served-By: web-b
X-Served-By: web-a
X-Served-By: web-b
X-Served-By: web-a
```

```console
$ docker compose logs gateway --no-log-prefix --since '2026-12-03T23:50:28Z' | grep 'upstream=' | grep -v '/sante'
172.20.0.1 [03/Dec/2026:23:50:28 +0000] "localhost/" 200 upstream=172.21.0.2:80
172.20.0.1 [03/Dec/2026:23:50:28 +0000] "localhost/" 200 upstream=172.21.0.2:80
172.20.0.1 [03/Dec/2026:23:50:28 +0000] "localhost/" 200 upstream=172.21.0.2:80
172.20.0.1 [03/Dec/2026:23:50:28 +0000] "localhost/" 200 upstream=172.21.0.2:80
172.20.0.1 [03/Dec/2026:23:50:28 +0000] "localhost/" 200 upstream=172.21.0.3:80
172.20.0.1 [03/Dec/2026:23:50:28 +0000] "localhost/" 200 upstream=172.21.0.2:80
172.20.0.1 [03/Dec/2026:23:50:28 +0000] "localhost/" 200 upstream=172.21.0.3:80
172.20.0.1 [03/Dec/2026:23:50:28 +0000] "localhost/" 200 upstream=172.21.0.2:80
172.20.0.1 [03/Dec/2026:23:50:28 +0000] "localhost/" 200 upstream=172.21.0.3:80
172.20.0.1 [03/Dec/2026:23:50:28 +0000] "localhost/" 200 upstream=172.21.0.2:80
```

```console
$ docker inspect -f '{{.Name}} {{range .NetworkSettings.Networks}}{{.IPAddress}} {{end}}' web-a web-b
/web-a 172.21.0.2
/web-b 172.21.0.3
```

**Vérifications automatiques :**

- ✔ Réponses de web-a sur 10 requêtes : 7
- ✔ Réponses de web-b sur 10 requêtes : 3
- ✔ Nombre total de réponses avec X-Served-By : 10
- ✔ Lignes du journal vers web-a (172.21.0.2) : 7
- ✔ Lignes du journal vers web-b (172.21.0.3) : 3

**Ce que le test prouve :** `gateway` répartit les requêtes du portail entre `web-a` et `web-b` (l’en-tête `X-Served-By` change d’une réponse à l’autre). Son journal enregistre pour chaque requête le chemin demandé, le code HTTP et l’adresse du serveur utilisé, et ces adresses correspondent à celles des conteneurs `web-a` et `web-b` relevées avec `docker inspect`.

### Test C – Réseaux et ports *(lot 1)*

**Commandes :**

```bash
docker network inspect portail-campus_web_net portail-campus_admin_net portail-campus_data_net --format '{{.Name}} : {{range .Containers}}{{.Name}} {{end}}'
docker ps --filter label=com.docker.compose.project=portail-campus --format 'table {{.Names}}\t{{.Ports}}'
docker inspect gateway db --format '{{.Name}} : {{range $k,$v := .NetworkSettings.Networks}}{{$k}} {{end}}'
docker compose exec gateway ping -c 1 db
```

**Résultat observé :**

```console
$ docker network inspect portail-campus_web_net portail-campus_admin_net portail-campus_data_net --format '{{.Name}} : {{range .Containers}}{{.Name}} {{end}}'
portail-campus_web_net : gateway web-b web-a
portail-campus_admin_net : adminer gateway
portail-campus_data_net : adminer db
```

```console
$ docker ps --filter label=com.docker.compose.project=portail-campus --format 'table {{.Names}}\t{{.Ports}}'
NAMES     PORTS
gateway   127.0.0.1:8080->80/tcp
adminer   8080/tcp
web-b     80/tcp
db        3306/tcp
web-a     80/tcp
```

```console
$ docker inspect gateway db --format '{{.Name}} : {{range $k,$v := .NetworkSettings.Networks}}{{$k}} {{end}}'
/gateway : portail-campus_admin_net portail-campus_web_net
/db : portail-campus_data_net
```

```console
$ docker compose exec -T gateway ping -c 1 db
ping: bad address 'db'
```

**Vérifications automatiques :**

- ✔ Membres de web_net : gateway web-a web-b
- ✔ Membres de admin_net : adminer gateway
- ✔ Membres de data_net : adminer db
- ✔ Services qui publient un port : gateway
- ✔ Port publié par gateway : 127.0.0.1:8080
- ✔ Réseaux communs à gateway et db : aucun
- ✔ ping de db depuis gateway : échoué

**Ce que le test prouve :** chaque réseau contient exactement les services prévus et seul `gateway` publie un port, lié à `127.0.0.1:8080`. `gateway` et `db` ne partagent aucun réseau et `gateway` ne résout même pas le nom `db` : le proxy ne peut pas joindre la base, seule `adminer` fait le lien entre les deux. Les ports affichés sans flèche (`80/tcp`, `8080/tcp`, `3306/tcp`) sont seulement exposés à l’intérieur des réseaux Docker : ils ne sont pas publiés sur l’hôte.

### Test D – Panne d'un serveur web *(lot 2)*

**Commandes :**

```bash
docker compose stop web-a
for i in $(seq 1 5); do curl -i -s http://localhost:8080/ | grep -iE "^(HTTP/|X-Served-By)"; done
docker compose logs gateway --no-log-prefix --since "<heure de début du test>" | grep "upstream=" | grep -v "/sante"
docker compose start web-a
for i in $(seq 1 20); do curl -i -s http://localhost:8080/ | grep -i "^X-Served-By"; sleep 1; done | sort | uniq -c
docker inspect -f '{{.State.StartedAt}}' gateway
```

**Résultat observé :**

```console
$ docker compose stop web-a
 Container web-a Stopping
 Container web-a Stopped

$ 5 requêtes au portail (code HTTP et X-Served-By)
requête 1 : 200 web-b
requête 2 : 200 web-b
requête 3 : 200 web-b
requête 4 : 200 web-b
requête 5 : 200 web-b
```

```console
$ docker compose logs gateway --no-log-prefix --since '2026-12-03T23:50:31Z' | grep 'upstream=' | grep -v '/sante'
172.20.0.1 [03/Dec/2026:23:50:33 +0000] "localhost/" 200 upstream=172.21.0.3:80
172.20.0.1 [03/Dec/2026:23:50:35 +0000] "localhost/" 200 upstream=172.21.0.2:80, 172.21.0.3:80
172.20.0.1 [03/Dec/2026:23:50:35 +0000] "localhost/" 200 upstream=172.21.0.3:80
172.20.0.1 [03/Dec/2026:23:50:35 +0000] "localhost/" 200 upstream=172.21.0.3:80
172.20.0.1 [03/Dec/2026:23:50:35 +0000] "localhost/" 200 upstream=172.21.0.3:80
```

```console
$ docker compose start web-a
 Container web-a Starting
 Container web-a Started

$ 20 requêtes espacées d'une seconde (X-Served-By), triées et comptées
7 web-a
13 web-b
```

```console
$ docker inspect -f 'gateway démarré le : {{.State.StartedAt}}' gateway
gateway démarré le : 2026-12-03T23:48:35.309608339Z
```

**Vérifications automatiques :**

- ✔ Requêtes en 200 avec X-Served-By: web-b pendant la panne (sur 5) : 5
- ✔ Réponses de web-a après redémarrage (sur 20) : 7
- ✔ Réponses de web-b après redémarrage (sur 20) : 13
- ✔ gateway non redémarrée (même date de démarrage) : 2026-12-03T23:48:35.309608339Z
- ℹ Requêtes rejouées vers l’autre serveur (deux adresses sur la même ligne du journal) : 1

**Ce que le test prouve :** l’arrêt de `web-a` n’interrompt pas le portail : `gateway` envoie les requêtes à `web-b`, qui répond à chaque fois en 200. Quand `web-a` redémarre, les deux serveurs répondent de nouveau, sans redémarrage de `gateway` (sa date de démarrage n’a pas changé).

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

**Si `gateway` s'arrête.** Seul `gateway` publie un port (`127.0.0.1:8080`) : le portail, Adminer et `/sante` deviennent tous injoignables depuis le poste hôte, alors que `web-a`, `web-b`, `adminer` et `db` continuent de tourner à l'intérieur de leurs réseaux Docker. On peut le vérifier avec `docker compose stop gateway` puis `curl -i http://localhost:8080/`, qui échoue avec « Connection refused ». Si le processus Nginx plante, la politique `restart: unless-stopped` du `compose.yaml` relance le conteneur. En revanche, un conteneur arrêté volontairement avec `docker compose stop` n'est pas relancé, et un conteneur bloqué sans s'arrêter n'est pas redémarré non plus.

**Si le poste hôte s'arrête.** Les cinq services s'arrêtent avec lui : le portail est totalement indisponible, car tout le déploiement repose sur une seule machine (point de défaillance unique). Les données de MariaDB restent sur le disque dans le volume `db_data`. Les conteneurs reviennent au redémarrage du poste si le démon Docker démarre automatiquement, grâce à `restart: unless-stopped`.

### Modification proposée pour réduire un risque *(lot 2)*

*Proposition, non mise en œuvre dans ce dépôt.* Pour détecter une panne de `gateway` même quand le processus ne s'arrête pas, on ajouterait un contrôle de santé sur `/sante` au service `gateway` :

```yaml
gateway:
  healthcheck:
    test: ["CMD", "wget", "-q", "-O", "-", "http://127.0.0.1/sante"]
    interval: 10s
    timeout: 3s
    retries: 3
```

L'état `unhealthy` apparaît alors dans `docker compose ps`, et un outil de supervision ou un orchestrateur peut relancer le conteneur. Pour réduire aussi le risque lié au poste hôte, il faudrait dupliquer le déploiement sur deux machines derrière un répartiteur de charge ou une adresse IP flottante, ou passer à un orchestrateur comme Kubernetes, qui est la suite naturelle de Docker Compose.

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

