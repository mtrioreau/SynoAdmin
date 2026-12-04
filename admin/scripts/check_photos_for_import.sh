#!/bin/bash

DESTINATAIRE="mtrioreau@gmail.com, atrioreau@hotmail.com"
EXPEDITEUR=$(grep 'smtp_from_mail' /usr/syno/etc/synosmtp.conf | cut -d '=' -f2 | tr -d '"')
SUJET="Photos à trier / importer"

DOSSIER="/volume1/photo/A importer/"
SEUIL_GO=5

# Conversion du seuil en octets (15 * 1024^3)
SEUIL_OCTETS=$((SEUIL_GO * 1024 * 1024 * 1024))

EXCLUSIONS_TABLEAU=("@eaDir")

# Vérification que le dossier existe
if [ ! -d "$DOSSIER" ]; then
    exit 1
fi

# Calcul de la taille totale en octets
TAILLE_TOTALE=$(du -sb "$DOSSIER" | cut -f1)
TAILLE_LISIBLE=$(du -sh "$DOSSIER" | cut -f1)

echo "Taille totale de '$DOSSIER' : $TAILLE_LISIBLE"

# Comparaison avec le seuil
if [ "$TAILLE_TOTALE" -gt "$SEUIL_OCTETS" ]; then
    
    # Construction du filtre d'exclusion pour le tableau
    FIND_EXCLUDES=()
    for EX in "${EXCLUSIONS_TABLEAU[@]}"; do
        FIND_EXCLUDES+=(-not -name "$EX")
    done

    # Génération du tableau dans une variable
    TABLEAU=$(
        printf "%-10s | %-12s | %s\n" "TAILLE" "FICHIERS" "SOUS-DOSSIER"
        echo "---------------------------------------------------------"
        find "$DOSSIER" -mindepth 1 -maxdepth 1 -type d "${FIND_EXCLUDES[@]}" | while read -r SOUS_DOSSIER; do
            TAILLE_SD=$(du -sh "$SOUS_DOSSIER" | cut -f1)
            NB_FICHIERS=$(find "$SOUS_DOSSIER" -type f | wc -l)
            NOM_SD=$(basename "$SOUS_DOSSIER")
            
            printf "%-10s | %-12s | %s\n" "$TAILLE_SD" "$NB_FICHIERS" "$NOM_SD"
        done
    )

    # Assemblage complet de l'e-mail (En-têtes + Corps)
    # Note : La ligne vide après Subject est obligatoire pour le protocole SMTP
    MESSAGE="To: $DESTINATAIRE
From: $EXPEDITEUR
Subject: $SUJET
MIME-Version: 1.0
Content-Type: text/html; charset=UTF-8

<html><body>
<pre><code>
Il y a quelques photos à trier ou à importer dans Lightroom... ($TAILLE_LISIBLE)

Détail des sous-dossiers (hors dossiers masqués) :
---------------------------------------------------------
$TABLEAU
</code></pre>
</body></html>
"

    # Envoi via ssmtp
    echo "$MESSAGE" | ssmtp "$DESTINATAIRE"
    
    echo "⚠️ Alerte déclenchée ($TAILLE_LISIBLE). E-mail envoyé à $DESTINATAIRE."
else
    echo "✅ La taille est inférieure à ${SEUIL_GO} Go."
fi
