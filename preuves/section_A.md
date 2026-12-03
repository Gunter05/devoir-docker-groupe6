### Test A – Construction et accès *(lot 1)*

**Commandes (depuis un clone neuf du dépôt) :**

```bash
git clone https://github.com/Gunter05/devoir-docker-groupe6.git
cd <dossier-du-depot>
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
adminer   adminer:4.8.1         "entrypoint.sh php -…"   adminer   24 minutes ago   Up 23 minutes             8080/tcp
db        mariadb:11.4.4        "docker-entrypoint.s…"   db        24 minutes ago   Up 23 minutes (healthy)   3306/tcp
gateway   nginx:1.27.3-alpine   "/docker-entrypoint.…"   gateway   24 minutes ago   Up 23 minutes             127.0.0.1:8080->80/tcp
web-a     portail-campus:1.0    "/docker-entrypoint.…"   web-a     24 minutes ago   Up 23 minutes             80/tcp
web-b     portail-campus:1.0    "/docker-entrypoint.…"   web-b     24 minutes ago   Up 23 minutes             80/tcp
```

```console
$ docker compose exec -T gateway nginx -t
nginx: the configuration file /etc/nginx/nginx.conf syntax is ok
nginx: configuration file /etc/nginx/nginx.conf test is successful
```

```console
$ curl -i -s http://localhost:8080/ | head -8
HTTP/1.1 200 OK
Server: nginx/1.27.3
Date: Thu, 03 Dec 2026 22:58:47 GMT
Content-Type: text/html
Content-Length: 772
Connection: keep-alive
Last-Modified: Thu, 03 Dec 2026 02:36:08 GMT
ETag: "6b10d598-304"
```

```console
$ curl -i -s http://localhost:8080/sante
HTTP/1.1 200 OK
Server: nginx/1.27.3
Date: Thu, 03 Dec 2026 22:58:47 GMT
Content-Type: text/plain
Content-Length: 3
Connection: keep-alive

OK
```

```console
$ curl -i -s -H 'Host: db.localhost' http://127.0.0.1:8080/ | head -5
HTTP/1.1 200 OK
Server: nginx/1.27.3
Date: Thu, 03 Dec 2026 22:58:47 GMT
Content-Type: text/html; charset=utf-8
Transfer-Encoding: chunked
```

```console
$ docker compose images web-a web-b
CONTAINER           REPOSITORY          TAG                 PLATFORM            IMAGE ID            SIZE                CREATED
web-a               portail-campus      1.0                 linux/amd64         d6f61cc06525        72MB                20 hours ago
web-b               portail-campus      1.0                 linux/amd64         d6f61cc06525        72MB                20 hours ago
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

- ✔ Services en cours d’exécution : 5
- ✔ État de santé de db : healthy
- ✔ Nombre d’ID d’image distincts pour web-a et web-b : 1
- ✔ http://localhost:8080/ (code HTTP) : 200
- ✔ http://localhost:8080/sante (code HTTP) : 200
- ✔ db.localhost:8080 (code HTTP) : 200

**Ce que le test prouve :** le projet démarre depuis un clone vierge avec les cinq services, MariaDB est en bonne santé et les trois adresses répondent. `web-a` et `web-b` ont le même ID d’image : `portail-campus:1.0` a été construite une fois et utilisée par deux conteneurs, et la page du portail ainsi que sa configuration (en-tête `X-Served-By`) sont bien contenues dans l’image.

