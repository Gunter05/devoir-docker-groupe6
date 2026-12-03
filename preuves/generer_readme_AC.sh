#!/usr/bin/env bash
# Génère les sections « Test A » et « Test C » du README avec les VRAIES sorties des commandes.
# À lancer depuis la racine du dépôt (clone neuf), après `docker compose up -d` et quand db est « healthy » :
#   bash preuves/generer_readme_AC.sh             -> écrit preuves/section_A.md et preuves/section_C.md
#   bash preuves/generer_readme_AC.sh --inserer   -> remplace aussi ces sections dans README.md (si les vérifications sont OK)
set -u
P=portail-campus
mkdir -p preuves
FA=preuves/section_A.md
FC=preuves/section_C.md
OUT=""

say()  { printf '%s\n' "$@" >> "$OUT"; }
bloc() {  # bloc "commande" : écrit la commande et sa sortie réelle dans un bloc de code
  { echo '```console'; echo "\$ $1"; bash -c "$1" 2>&1 | sed 's/[[:space:]]*$//'; echo '```'; echo; } >> "$OUT"
}
verdict() {  # verdict "libellé" "valeur" "attendu"
  if [ "$2" = "$3" ]; then say "- ✔ $1 : $2"; return 0; else say "- ✘ $1 : $2 (attendu : $3)"; return 1; fi
}

############################ Test A ############################
OUT=$FA; : > "$OUT"; A_OK=1
URL=$(git remote get-url origin 2>/dev/null || echo '<url-du-depot>')
say '### Test A – Construction et accès *(lot 1)*' ''
say '**Commandes (depuis un clone neuf du dépôt) :**' ''
say '```bash' "git clone $URL" 'cd <dossier-du-depot>' 'cp .env.example .env' 'docker compose config' \
    'docker compose build web-a' 'docker compose up -d' 'docker compose ps' 'docker compose exec gateway nginx -t' \
    'docker compose images web-a web-b' '```' ''
say '**Résultat observé :**' ''
bloc 'docker compose ps'
bloc 'docker compose exec -T gateway nginx -t'
bloc "curl -i -s http://localhost:8080/ | tr -d '\\r' | grep -iE '^(HTTP/|X-Served-By|Content-Type)'"
bloc 'curl -i -s http://localhost:8080/sante'
bloc "curl -i -s -H 'Host: db.localhost' http://127.0.0.1:8080/ | head -5"
bloc 'docker compose images web-a web-b'
bloc 'docker run --rm --entrypoint cat portail-campus:1.0 /usr/share/nginx/html/index.html | grep -E "<h1>|Groupe"'
bloc 'docker run --rm --entrypoint cat portail-campus:1.0 /etc/nginx/conf.d/default.conf | grep X-Served-By'

running=$(docker compose ps --status running -q 2>/dev/null | wc -l | tr -d ' ')
health=$(docker inspect -f '{{.State.Health.Status}}' db 2>/dev/null)
nids=$(docker inspect -f '{{.Image}}' web-a web-b 2>/dev/null | sort -u | wc -l | tr -d ' ')
code_portail=$(curl -s -o /dev/null -w '%{http_code}' http://localhost:8080/)
code_sante=$(curl -s -o /dev/null -w '%{http_code}' http://localhost:8080/sante)
code_admin=$(curl -s -o /dev/null -w '%{http_code}' -H 'Host: db.localhost' http://127.0.0.1:8080/)
servedby=$(curl -s -D - -o /dev/null http://localhost:8080/ | tr -d '\r' | awk -F': ' 'tolower($1)=="x-served-by"{print $2}')
say '**Vérifications automatiques :**' ''
case "$servedby" in web-a|web-b) say "- ✔ En-tête X-Served-By du portail : $servedby" ;; *) say "- ✘ En-tête X-Served-By du portail : ${servedby:-absent} (attendu : web-a ou web-b)"; A_OK=0 ;; esac
verdict 'Services en cours d’exécution' "$running" 5          || A_OK=0
verdict 'État de santé de db' "${health:-inconnu}" healthy      || A_OK=0
verdict 'Nombre d’ID d’image distincts pour web-a et web-b' "$nids" 1 || A_OK=0
verdict 'http://localhost:8080/ (code HTTP)' "$code_portail" 200 || A_OK=0
verdict 'http://localhost:8080/sante (code HTTP)' "$code_sante" 200 || A_OK=0
verdict 'db.localhost:8080 (code HTTP)' "$code_admin" 200       || A_OK=0
say ''
if [ $A_OK = 1 ]; then
  say '**Ce que le test prouve :** le projet démarre depuis un clone vierge avec les cinq services, MariaDB est en bonne santé et les trois adresses répondent. `web-a` et `web-b` ont le même ID d’image : `portail-campus:1.0` a été construite une fois et utilisée par deux conteneurs, et la page du portail ainsi que sa configuration (en-tête `X-Served-By`) sont bien contenues dans l’image.' ''
else
  say '> ⚠ Au moins une vérification a échoué : ne pas utiliser cette section telle quelle. Corriger le problème et relancer le script.' ''
fi

############################ Test C ############################
OUT=$FC; : > "$OUT"; C_OK=1
say '### Test C – Réseaux et ports *(lot 1)*' ''
say '**Commandes :**' ''
say '```bash' "docker network inspect ${P}_web_net ${P}_admin_net ${P}_data_net --format '{{.Name}} : {{range .Containers}}{{.Name}} {{end}}'" \
    "docker ps --filter label=com.docker.compose.project=$P --format 'table {{.Names}}\t{{.Ports}}'" \
    "docker inspect gateway db --format '{{.Name}} : {{range \$k,\$v := .NetworkSettings.Networks}}{{\$k}} {{end}}'" \
    'docker compose exec gateway ping -c 1 db' '```' ''
say '**Résultat observé :**' ''
bloc "docker network inspect ${P}_web_net ${P}_admin_net ${P}_data_net --format '{{.Name}} : {{range .Containers}}{{.Name}} {{end}}'"
bloc "docker ps --filter label=com.docker.compose.project=$P --format 'table {{.Names}}\t{{.Ports}}'"
bloc "docker inspect gateway db --format '{{.Name}} : {{range \$k,\$v := .NetworkSettings.Networks}}{{\$k}} {{end}}'"
bloc 'docker compose exec -T gateway ping -c 1 db'

mem()  { docker network inspect "${P}_$1" --format '{{range .Containers}}{{.Name}} {{end}}' 2>/dev/null | tr ' ' '\n' | sed '/^$/d' | sort | paste -sd' ' -; }
nets() { docker inspect -f '{{range $k,$v := .NetworkSettings.Networks}}{{$k}}{{"\n"}}{{end}}' "$1" 2>/dev/null | sed '/^$/d' | sort; }
published=$(docker ps --filter "label=com.docker.compose.project=$P" --format '{{.Names}}|{{.Ports}}' | grep -- '->' | cut -d'|' -f1 | sort -u | paste -sd' ' -)
bindgw=$(docker port gateway 80/tcp 2>/dev/null | head -1)
common=$(comm -12 <(nets gateway) <(nets db) | paste -sd' ' -)
if docker compose exec -T gateway ping -c 1 db >/dev/null 2>&1; then pingres='réussi'; else pingres='échoué'; fi
say '**Vérifications automatiques :**' ''
verdict 'Membres de web_net' "$(mem web_net)" 'gateway web-a web-b'   || C_OK=0
verdict 'Membres de admin_net' "$(mem admin_net)" 'adminer gateway'   || C_OK=0
verdict 'Membres de data_net' "$(mem data_net)" 'adminer db'          || C_OK=0
verdict 'Services qui publient un port' "${published:-aucun}" gateway || C_OK=0
verdict 'Port publié par gateway' "${bindgw:-aucun}" '127.0.0.1:8080' || C_OK=0
verdict 'Réseaux communs à gateway et db' "${common:-aucun}" aucun    || C_OK=0
verdict 'ping de db depuis gateway' "$pingres" 'échoué'               || C_OK=0
say ''
if [ $C_OK = 1 ]; then
  say '**Ce que le test prouve :** chaque réseau contient exactement les services prévus et seul `gateway` publie un port, lié à `127.0.0.1:8080`. `gateway` et `db` ne partagent aucun réseau et `gateway` ne résout même pas le nom `db` : le proxy ne peut pas joindre la base, seule `adminer` fait le lien entre les deux. Les ports affichés sans flèche (`80/tcp`, `8080/tcp`, `3306/tcp`) sont seulement exposés à l’intérieur des réseaux Docker : ils ne sont pas publiés sur l’hôte.' ''
else
  say '> ⚠ Au moins une vérification a échoué : ne pas utiliser cette section telle quelle. Corriger le problème et relancer le script.' ''
fi

echo "Sections écrites : $FA (vérifications $([ $A_OK = 1 ] && echo OK || echo ÉCHEC)) et $FC (vérifications $([ $C_OK = 1 ] && echo OK || echo ÉCHEC))"

############################ Insertion dans le README ############################
if [ "${1:-}" = "--inserer" ]; then
  [ -f README.md ] || { echo "README.md introuvable ici."; exit 1; }
  python3 - "$A_OK" "$C_OK" "$FA" "$FC" <<'PY'
import re, sys
a_ok, c_ok, fa, fc = sys.argv[1:5]
s = open('README.md', encoding='utf-8').read()
def remplacer(s, lettre, suivante, ok, fichier):
    if ok != '1':
        print(f"Test {lettre} : vérifications en échec, README non modifié."); return s
    new = open(fichier, encoding='utf-8').read().rstrip('\n') + '\n\n'
    pat = re.compile(rf"### Test {lettre} .*?(?=### Test {suivante})", re.S)
    if not pat.search(s):
        print(f"Test {lettre} : section introuvable dans README.md."); return s
    print(f"Test {lettre} : section remplacée.")
    return pat.sub(lambda m: new, s, count=1)
s = remplacer(s, 'A', 'B', a_ok, fa)
s = remplacer(s, 'C', 'D', c_ok, fc)
open('README.md', 'w', encoding='utf-8').write(s)
PY
fi
