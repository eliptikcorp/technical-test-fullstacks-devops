#!/bin/bash
set -e

# --- Variables ---
RELEASES_DIR="deploy/releases"
CURRENT_SYMLINK="deploy/current"

# --- Vérification des releases existantes ---
if [ ! -d "$RELEASES_DIR" ] || [ -z "$(ls -A $RELEASES_DIR)" ]; then
  echo "No releases found. Cannot rollback."
  exit 1
fi

# Trouver les deux dernières releases (la courante et la précédente)
RELEASES=($(ls -r $RELEASES_DIR))
CURRENT_RELEASE=${RELEASES[0]}
PREVIOUS_RELEASE=${RELEASES[1]}

if [ -z "$PREVIOUS_RELEASE" ]; then
  echo "No previous release found to roll back to."
  exit 1
fi

echo "Current release: $CURRENT_RELEASE"
echo "Rolling back to previous release: $PREVIOUS_RELEASE"

# --- Bascule Atomique (Symlink) vers la version précédente ---
ln -sfn $RELEASES_DIR/$PREVIOUS_RELEASE $CURRENT_SYMLINK

# --- Redémarrage des services avec la configuration de la release précédente ---
echo "Restarting services with the previous configuration..."
docker-compose -f $CURRENT_SYMLINK/docker-compose.yml --project-name devops-prod up -d

echo "Rollback successful! Current release is now $PREVIOUS_RELEASE"

# --- Optionnel: Nettoyage de la release défectueuse ---
# echo "Cleaning up the failed release: $CURRENT_RELEASE"
# rm -rf $RELEASES_DIR/$CURRENT_RELEASE