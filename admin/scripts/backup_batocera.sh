#!/bin/bash

# Script de backup rsync - Batocera vers NAS
# Source: //BATOCERA/SHARE
# Destination: /volume1/download/Retrogaming

# Configuration
SOURCE_HOST="BATOCERA"
SOURCE_SHARE="userdata"
SOURCE_USER="root"
SOURCE_PORT="22"
DEST_DIR="/volume1/download/Retrogaming"
LOG_FILE="/volume1/download/backup_batocera.log"

# Fonction de log
log() {
    echo "[$(date '+%Y-%m-%d %H:%M:%S')] $1" | tee -a "$LOG_FILE"
}

# Fonction d'erreur
error_exit() {
    echo "[ERREUR] $1" | tee -a "$LOG_FILE"
    exit 1
}

# Début du script
echo "=== Backup Batocera vers NAS ==="
log "Début du backup"

# Récupération de l'IP
SOURCE_IP=$(nmblookup "$SOURCE_HOST" | awk '/^[0-9]/ {print $1}')

if [ -z "$SOURCE_IP" ]; then
    error_exit "Impossible de résoudre l'adresse IP de $SOURCE_HOST"
fi

log "Adresse IP de $SOURCE_HOST : $SOURCE_IP"


# Test de connectivité SSH
log "Test de connectivité SSH avec $SOURCE_IP..."
if ! ssh -o ConnectTimeout=5 -o StrictHostKeyChecking=no -i /volume1/admin/ssh/id_ed25519 -p $SOURCE_PORT "$SOURCE_USER@$SOURCE_IP" "echo OK" > /dev/null 2>&1; then
    error_exit "Impossible de se connecter en SSH à ${SOURCE_USER}@${SOURCE_IP}:${SSH_PORT}. Vérifiez que la clé SSH est configurée."
fi

# Vérification de l'existence du répertoire de destination
if [ ! -d "$DEST_DIR" ]; then
    error_exit "Le répertoire de destination n'existe pas: $DEST_DIR"
fi

# Exécution de rsync
log "Lancement de rsync..."
echo "Synchronisation en cours..."

rsync -avh --progress \
    -e "ssh -p ${SOURCE_PORT} -o StrictHostKeyChecking=no -i /volume1/admin/ssh/id_ed25519" \
    --delete \
    --exclude='lost+found' \
    --exclude='.Trash-*' \
    --stats \
    "${SOURCE_USER}@${SOURCE_IP}:/${SOURCE_SHARE}/" "$DEST_DIR/" 2>&1 | tee -a "$LOG_FILE"

RSYNC_EXIT=$?

# Vérification du résultat
if [ $RSYNC_EXIT -eq 0 ]; then
    echo "✓ Backup terminé avec succès"
    log "Backup terminé avec succès"
else
    echo "✗ Erreur lors du backup (code: $RSYNC_EXIT)"
    log "Erreur rsync (code: $RSYNC_EXIT)"
fi

log "Fin du script"
echo "=== Terminé ==="

exit $RSYNC_EXIT