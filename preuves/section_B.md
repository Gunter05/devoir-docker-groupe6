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

