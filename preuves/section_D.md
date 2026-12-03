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

