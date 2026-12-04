#!/bin/bash

DESTINATAIRE="mtrioreau@gmail.com"
EXPEDITEUR=$(grep 'smtp_from_mail' /usr/syno/etc/synosmtp.conf | cut -d '=' -f2 | tr -d '"')
SUJET="Healthchecks"

# Envoi de l'e-mail avec les en-têtes MIME HTML
{
  echo "To: $DESTINATAIRE"
  echo "From: $EXPEDITEUR"
  echo "Subject: $SUJET"
  echo "MIME-Version: 1.0"
  echo "Content-Type: text/html; charset=UTF-8"
  echo ""
  echo "<html><body>"
  echo "<p style='text-align: center;'><img src='https://healthchecks.io/badge/5a551b86-e407-482d-a047-cca2ed/c2vzRO43.svg' alt='Statut healthchecks.io'></p>"
  echo "</body></html>"
} | ssmtp "$DESTINATAIRE"
