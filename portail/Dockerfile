# Image du portail du campus (Groupe 6) : portail-campus:1.0
FROM nginx:1.27.3-alpine

# Configuration du serveur web (en-tête X-Served-By) et page du portail
COPY default.conf /etc/nginx/conf.d/default.conf
COPY index.html /usr/share/nginx/html/index.html

EXPOSE 80
