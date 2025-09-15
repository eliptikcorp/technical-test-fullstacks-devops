#!/bin/bash
set -e # Arrête le script si une commande échoue

# --- Variables ---
TIMESTAMP=$(date +"%Y%m%d%H%M%S")
RELEASE_DIR="deploy/releases/$TIMESTAMP"
DOCKER_COMPOSE_FILE="deploy/docker-compose.yml"
CURRENT_SYMLINK="deploy/current"

# --- Création du répertoire de la release ---
echo "Creating release directory: $RELEASE_DIR"
mkdir -p $RELEASE_DIR

# --- Génération du manifeste de la release ---
echo "Generating manifest file..."
cat << EOF > $RELEASE_DIR/manifest.json
{
  "tag": "${GITHUB_SHA:-local}",
  "sha": "$(git rev-parse HEAD)",
  "date": "$(date -u +"%Y-%m-%dT%H:%M:%SZ")",
  "job-runner": "${GITHUB_RUNNER_NAME:-local}"
}
EOF

# Copie du docker-compose pour cette release
cp $DOCKER_COMPOSE_FILE $RELEASE_DIR/

# --- Lancement des conteneurs ---
echo "Starting services with Docker Compose..."
# Le -f précise le fichier à utiliser, et --project-name isole cet environnement
docker-compose -f $RELEASE_DIR/docker-compose.yml --project-name devops-prod up -d

# --- Bascule Atomique (Symlink) ---
echo "Switching current symlink to the new release..."
# Crée ou met à jour le lien symbolique de manière atomique
ln -sfn $RELEASE_DIR $CURRENT_SYMLINK

echo "Deployment successful! Current release is now $TIMESTAMP"