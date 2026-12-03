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

