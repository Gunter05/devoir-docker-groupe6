#!/usr/bin/env bash
# Génère les sections « Test B » et « Test D » du README avec les VRAIES sorties des commandes.
# À lancer depuis la racine du dépôt, quand les 5 services tournent (docker compose up -d) :
#   bash preuves/generer_readme_BD.sh             -> écrit preuves/section_B.md et preuves/section_D.md
#   bash preuves/generer_readme_BD.sh --inserer   -> remplace aussi ces sections dans README.md (si les vérifications sont OK)
# Durée : environ 40 secondes (le test D arrête puis redémarre web-a).
set -u
P=portail-campus
mkdir -p preuves
FB=preuves/section_B.md
FD=preuves/section_D.md
TMP=$(mktemp -d)
OUT=""

say()  { printf '%s\n' "$@" >> "$OUT"; }
bloc() { { echo '```console'; echo "\$ $1"; bash -c "$1" 2>&1 | tr -d '\r' | sed 's/[[:space:]]*$//'; echo '```'; echo; } >> "$OUT"; }
okv()  { if [ "$3" = 1 ]; then say "- ✔ $1 : $2"; return 0; else say "- ✘ $1 : $2"; return 1; fi; }
ge()   { [ "$1" -ge "$2" ] 2>/dev/null && echo 1 || echo 0; }
eq()   { [ "$1" = "$2" ] && echo 1 || echo 0; }
ipof() { docker inspect -f "{{(index .NetworkSettings.Networks \"${P}_web_net\").IPAddress}}" "$1" 2>/dev/null; }
req()  {  # affiche « <code HTTP> <X-Served-By> »
  local h code sb
  h=$(curl -s -o /dev/null --max-time 15 -D - http://localhost:8080/ | tr -d '\r')
  code=$(printf '%s\n' "$h" | head -1 | awk '{print $2}')
  sb=$(printf '%s\n' "$h" | awk -F': ' 'tolower($1)=="x-served-by"{print $2}')
  echo "${code:-000} ${sb:--}"
}

############################ Test B ############################
OUT=$FB; : > "$OUT"; B_OK=1
start=$(date -u +%Y-%m-%dT%H:%M:%SZ)
say '### Test B – Répartition *(lot 2)*' '' '**Commandes :**' '' '```bash'
say 'for i in $(seq 1 10); do curl -i -s http://localhost:8080/ | grep -i "^X-Served-By"; done'
say 'docker compose logs gateway --no-log-prefix --since "<heure de début du test>" | grep "upstream=" | grep -v "/sante"'
say "docker inspect -f '{{.Name}} {{range .NetworkSettings.Networks}}{{.IPAddress}} {{end}}' web-a web-b"
say '```' '' '**Résultat observé :**' ''
{ echo '```console'
  echo '$ for i in $(seq 1 10); do curl -i -s http://localhost:8080/ | grep -i "^X-Served-By"; done'
  for i in $(seq 1 10); do curl -i -s --max-time 15 http://localhost:8080/ | tr -d '\r' | grep -i '^X-Served-By'; done | tee "$TMP/b.txt"
  echo '```'; echo; } >> "$OUT"
bloc "docker compose logs gateway --no-log-prefix --since '$start' | grep 'upstream=' | grep -v '/sante'"
bloc "docker inspect -f '{{.Name}} {{range .NetworkSettings.Networks}}{{.IPAddress}} {{end}}' web-a web-b"

na=$(grep -c 'web-a' "$TMP/b.txt"); nb=$(grep -c 'web-b' "$TMP/b.txt")
ipa=$(ipof web-a); ipb=$(ipof web-b)
logs=$(docker compose logs gateway --no-log-prefix --since "$start" 2>/dev/null | grep 'upstream=' | grep -v '/sante')
la=$(printf '%s\n' "$logs" | grep -c "upstream=${ipa}:80"); lb=$(printf '%s\n' "$logs" | grep -c "upstream=${ipb}:80")
say '**Vérifications automatiques :**' ''
okv 'Réponses de web-a sur 10 requêtes' "$na" "$(ge "$na" 1)" || B_OK=0
okv 'Réponses de web-b sur 10 requêtes' "$nb" "$(ge "$nb" 1)" || B_OK=0
okv 'Nombre total de réponses avec X-Served-By' "$((na+nb))" "$(eq "$((na+nb))" 10)" || B_OK=0
okv "Lignes du journal vers web-a (${ipa:-IP inconnue})" "$la" "$(ge "$la" 1)" || B_OK=0
okv "Lignes du journal vers web-b (${ipb:-IP inconnue})" "$lb" "$(ge "$lb" 1)" || B_OK=0
say ''
if [ $B_OK = 1 ]; then
  say '**Ce que le test prouve :** `gateway` répartit les requêtes du portail entre `web-a` et `web-b` (l’en-tête `X-Served-By` change d’une réponse à l’autre). Son journal enregistre pour chaque requête le chemin demandé, le code HTTP et l’adresse du serveur utilisé, et ces adresses correspondent à celles des conteneurs `web-a` et `web-b` relevées avec `docker inspect`.' ''
else
  say '> ⚠ Au moins une vérification a échoué : ne pas utiliser cette section telle quelle. Corriger le problème et relancer le script.' ''
fi

############################ Test D ############################
OUT=$FD; : > "$OUT"; D_OK=1
gw_avant=$(docker inspect -f '{{.State.StartedAt}}' gateway 2>/dev/null)
start=$(date -u +%Y-%m-%dT%H:%M:%SZ)
say '### Test D – Panne d'"'"'un serveur web *(lot 2)*' '' '**Commandes :**' '' '```bash'
say 'docker compose stop web-a' \
    'for i in $(seq 1 5); do curl -i -s http://localhost:8080/ | grep -iE "^(HTTP/|X-Served-By)"; done' \
    'docker compose logs gateway --no-log-prefix --since "<heure de début du test>" | grep "upstream=" | grep -v "/sante"' \
    'docker compose start web-a' \
    'for i in $(seq 1 20); do curl -i -s http://localhost:8080/ | grep -i "^X-Served-By"; sleep 1; done | sort | uniq -c' \
    "docker inspect -f '{{.State.StartedAt}}' gateway" '```' '' '**Résultat observé :**' ''
{ echo '```console'; echo '$ docker compose stop web-a'; docker compose stop web-a 2>&1 | tr -d '\r' | sed 's/[[:space:]]*$//'
  echo; echo '$ 5 requêtes au portail (code HTTP et X-Served-By)'
  for i in 1 2 3 4 5; do echo "requête $i : $(req)"; done | tee "$TMP/d_panne.txt"
  echo '```'; echo; } >> "$OUT"
bloc "docker compose logs gateway --no-log-prefix --since '$start' | grep 'upstream=' | grep -v '/sante'"
{ echo '```console'; echo '$ docker compose start web-a'; docker compose start web-a 2>&1 | tr -d '\r' | sed 's/[[:space:]]*$//'; } >> "$OUT"
for i in $(seq 1 30); do [ "$(docker inspect -f '{{.State.Running}}' web-a 2>/dev/null)" = true ] && break; sleep 1; done
{ echo; echo "\$ 20 requêtes espacées d'une seconde (X-Served-By), triées et comptées"
  for i in $(seq 1 20); do r=$(req); echo "${r#* }"; sleep 1; done > "$TMP/d_apres.txt"
  sort "$TMP/d_apres.txt" | uniq -c | sed 's/^ *//'
  echo '```'; echo; } >> "$OUT"
bloc "docker inspect -f 'gateway démarré le : {{.State.StartedAt}}' gateway"

n200b=$(grep -c ' 200 web-b$' "$TMP/d_panne.txt")
ra=$(grep -c 'web-a' "$TMP/d_apres.txt"); rb=$(grep -c 'web-b' "$TMP/d_apres.txt")
gw_apres=$(docker inspect -f '{{.State.StartedAt}}' gateway 2>/dev/null)
nretry=$(docker compose logs gateway --no-log-prefix --since "$start" 2>/dev/null | grep 'upstream=' | grep -v '/sante' | grep -c 'upstream=[^ ]*, ')
say '**Vérifications automatiques :**' ''
okv 'Requêtes en 200 avec X-Served-By: web-b pendant la panne (sur 5)' "$n200b" "$(eq "$n200b" 5)" || D_OK=0
okv 'Réponses de web-a après redémarrage (sur 20)' "$ra" "$(ge "$ra" 1)" || D_OK=0
okv 'Réponses de web-b après redémarrage (sur 20)' "$rb" "$(ge "$rb" 1)" || D_OK=0
okv 'gateway non redémarrée (même date de démarrage)' "${gw_apres:-inconnue}" "$([ -n "$gw_avant" ] && eq "$gw_avant" "$gw_apres" || echo 0)" || D_OK=0
say "- ℹ Requêtes rejouées vers l’autre serveur (deux adresses sur la même ligne du journal) : $nretry"
say ''
if [ $D_OK = 1 ]; then
  say '**Ce que le test prouve :** l’arrêt de `web-a` n’interrompt pas le portail : `gateway` envoie les requêtes à `web-b`, qui répond à chaque fois en 200. Quand `web-a` redémarre, les deux serveurs répondent de nouveau, sans redémarrage de `gateway` (sa date de démarrage n’a pas changé).' ''
else
  say '> ⚠ Au moins une vérification a échoué : ne pas utiliser cette section telle quelle. Corriger le problème et relancer le script. (Si web-a ne répond plus après son redémarrage, vérifier que son adresse IP n’a pas changé avec `docker inspect` : Nginx garde l’adresse résolue au démarrage.)' ''
fi

echo "Sections écrites : $FB (vérifications $([ $B_OK = 1 ] && echo OK || echo ÉCHEC)) et $FD (vérifications $([ $D_OK = 1 ] && echo OK || echo ÉCHEC))"
rm -rf "$TMP"

############################ Insertion dans le README ############################
if [ "${1:-}" = "--inserer" ]; then
  [ -f README.md ] || { echo "README.md introuvable ici."; exit 1; }
  python3 - "$B_OK" "$D_OK" "$FB" "$FD" <<'PY'
import re, sys
b_ok, d_ok, fb, fd = sys.argv[1:5]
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
s = remplacer(s, 'B', 'C', b_ok, fb)
s = remplacer(s, 'D', 'E', d_ok, fd)
open('README.md', 'w', encoding='utf-8').write(s)
PY
fi
