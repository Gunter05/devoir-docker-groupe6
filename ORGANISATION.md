# Organisation du groupe 6

## Règles Git
- Une branche par lot : `lot1-image-reseaux`, `lot2-proxy`, `lot3-base`.
- Chacun commit avec **son propre nom** :
  `git config user.name "Votre Nom"` et `git config user.email "votre@email"`.
- Fusion dans `main` par Pull Request ou `git merge`, après vérification que `docker compose up -d` fonctionne.
- Ne jamais committer `.env`.

## Lot 1 – Image, réseaux et schéma
- [ ] `portail/Dockerfile`, `portail/index.html`, `portail/default.conf`
- [ ] Services `web-a` / `web-b` et réseaux dans `compose.yaml`
- [ ] Test A (même ID d'image : `docker compose images web-a web-b`)
- [ ] Test C (`docker network inspect`, un seul port publié, gateway et db sans réseau commun)
- [ ] README : groupe, schéma, démarrage, preuves A et C

## Lot 2 – Reverse proxy et pannes web
- [ ] `proxy/default.conf` : timeouts, nouvelle tentative, journaux (voir les `TODO LOT 2`)
- [ ] Test B (10 requêtes `curl -i`, adresses dans `docker compose logs gateway`)
- [ ] Test D (`stop web-a`, 5 requêtes, `start web-a`, sans redémarrer gateway)
- [ ] README : preuves B et D, section « gateway ou poste hôte arrêté » + modification proposée

## Lot 3 – Base, persistance et risques
- [ ] Vérifier `db`, `adminer`, `.env`, `healthcheck`, volume `db_data`
- [ ] Test E (arrêt de `db`, connexion Adminer en échec, `/sante` toujours OK)
- [ ] Test F (`CREATE TABLE verification ...` / `INSERT ... 'Groupe 6'`, `down` puis `up -d`)
- [ ] README : preuves E et F, explication de `-v`, problème rencontré, assemblage final

## Démonstration (5 min)
1. Lot 1 (≈1 min 40) : architecture, image unique, réseaux.
2. Lot 2 (≈1 min 40) : répartition, arrêt de `web-a`, logs.
3. Lot 3 (≈1 min 40) : Adminer, panne de `db`, persistance, limites.

## Rappels
- Ne pas lancer `docker compose down -v` avant d'avoir fait la preuve du test F.
- Après `docker compose start web-a`, si `gateway` ne retrouve pas `web-a` (IP changée), noter le cas dans le README.
