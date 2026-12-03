#!/usr/bin/env python3
"""Corrige le README : placeholders, ligne TODO, ligne vide manquante, et rédige les deux sections de risques.
À lancer depuis la racine du dépôt :
    python3 preuves/finaliser_readme.py --tsofack "TSOFACK Prénom Nom"
Le script peut être relancé sans danger (il ne remplace que ce qui reste à corriger)."""
import argparse, re

ap = argparse.ArgumentParser()
ap.add_argument('--tsofack', help='Nom complet de TSOFACK pour le tableau des membres, ex. "TSOFACK Prénom Nom"')
a = ap.parse_args()

URL = 'https://github.com/Gunter05/devoir-docker-groupe6.git'
DIR = 'devoir-docker-groupe6'

s = open('README.md', encoding='utf-8').read()

if a.tsofack:
    s = s.replace('TSOFACK *(prénom à compléter)*', a.tsofack)
s = re.sub(r'\n\n> \*\*TODO lot 1\*\*[^\n]*\n', '\n', s)
s = s.replace('git clone <url-du-depot>', f'git clone {URL}').replace('<dossier-du-depot>', DIR)
s = re.sub(r'([^\n])\n(## Limites et risques)', r'\1\n\n\2', s)

R1 = "### Que se passe-t-il si `gateway` ou le poste hôte s'arrête ? *(lot 2)*\n*À rédiger.*"
T1 = """### Que se passe-t-il si `gateway` ou le poste hôte s'arrête ? *(lot 2)*

**Si `gateway` s'arrête.** Seul `gateway` publie un port (`127.0.0.1:8080`) : le portail, Adminer et `/sante` deviennent tous injoignables depuis le poste hôte, alors que `web-a`, `web-b`, `adminer` et `db` continuent de tourner à l'intérieur de leurs réseaux Docker. On peut le vérifier avec `docker compose stop gateway` puis `curl -i http://localhost:8080/`, qui échoue avec « Connection refused ». Si le processus Nginx plante, la politique `restart: unless-stopped` du `compose.yaml` relance le conteneur. En revanche, un conteneur arrêté volontairement avec `docker compose stop` n'est pas relancé, et un conteneur bloqué sans s'arrêter n'est pas redémarré non plus.

**Si le poste hôte s'arrête.** Les cinq services s'arrêtent avec lui : le portail est totalement indisponible, car tout le déploiement repose sur une seule machine (point de défaillance unique). Les données de MariaDB restent sur le disque dans le volume `db_data`. Les conteneurs reviennent au redémarrage du poste si le démon Docker démarre automatiquement, grâce à `restart: unless-stopped`."""

R2 = "### Modification proposée pour réduire un risque *(lot 2)*\n*À rédiger.*"
T2 = """### Modification proposée pour réduire un risque *(lot 2)*

*Proposition, non mise en œuvre dans ce dépôt.* Pour détecter une panne de `gateway` même quand le processus ne s'arrête pas, on ajouterait un contrôle de santé sur `/sante` au service `gateway` :

```yaml
gateway:
  healthcheck:
    test: ["CMD", "wget", "-q", "-O", "-", "http://127.0.0.1/sante"]
    interval: 10s
    timeout: 3s
    retries: 3
```

L'état `unhealthy` apparaît alors dans `docker compose ps`, et un outil de supervision ou un orchestrateur peut relancer le conteneur. Pour réduire aussi le risque lié au poste hôte, il faudrait dupliquer le déploiement sur deux machines derrière un répartiteur de charge ou une adresse IP flottante, ou passer à un orchestrateur comme Kubernetes, qui est la suite naturelle de Docker Compose."""

for ancien, nouveau, nom in ((R1, T1, 'section gateway/poste hôte'), (R2, T2, 'section modification proposée')):
    if ancien in s:
        s = s.replace(ancien, nouveau, 1); print(f'{nom} : rédigée.')
    else:
        print(f'{nom} : déjà rédigée ou introuvable, non modifiée.')

open('README.md', 'w', encoding='utf-8').write(s)
print('README.md mis à jour.')
