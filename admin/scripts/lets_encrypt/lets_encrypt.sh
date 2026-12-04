#!/bin/sh
set -eu

HC_URL="https://hc-ping.com/640d18fa-85af-4c27-89f5-7cc740f39be1"

curl -fsS -m 10 --retry 5 "$HC_URL/start" > /dev/null

# ==========================================
#         CONFIGURATION À REMPLIR
# ==========================================

DOMAIN="trioreau.com"
SUBDOMAINS="home drive photo nas backup"

EMAIL="mtrioreau@gmail.com"

ACME_VERSION="3.1.6"   # check that this tag exists on GitHub

SCRIPT_DIR="/volume1/admin/scripts/lets_encrypt"
ACME_DIR="${SCRIPT_DIR}/acme_bin"     # persistent: account, keys, certificates
ACME_TMP="${SCRIPT_DIR}/acme_temp"    # disposable: installer only
ACME_SH="${ACME_DIR}/acme.sh"

# Secret kept outside the script (defines INFOMANIAK_API_TOKEN)
. "${SCRIPT_DIR}/conf/infomaniak_api_token.txt"
export INFOMANIAK_API_TOKEN

# ==========================================
#           PRÉPARATION DU SCRIPT
# ==========================================

# 1. Construction dynamique des arguments pour les sous-domaines
ACME_ARGS=""
FIRST_SUBDOMAIN=""

for sub in $SUBDOMAINS; do
    # On assemble le sous-domaine complet en utilisant $DOMAIN
    FULL_SUB="${sub}.${DOMAIN}"
    
    # On retient le tout premier sous-domaine pour le hook de déploiement
    if [ -z "$FIRST_SUBDOMAIN" ]; then
        FIRST_SUBDOMAIN="$FULL_SUB"
    fi
    
    # On empile les arguments -d
    ACME_ARGS="${ACME_ARGS} -d ${FULL_SUB}"
done

# 2. Export des variables
export LE_WORKING_DIR="${ACME_DIR}"
export PATH=/usr/syno/sbin:/usr/syno/bin:$PATH
export SYNO_USE_TEMP_ADMIN=1
export SYNO_SCHEME="https"
export SYNO_HOSTNAME="localhost"
export SYNO_PORT="9443"
export SYNO_CERTIFICATE="${FIRST_SUBDOMAIN}"
export SYNO_CREATE=1

# 3. Install or update acme.sh, pinned to a chosen version
export BRANCH="${ACME_VERSION}"   # read by get.acme.sh and acme.sh --install-online

installed_version() {
    "${ACME_SH}" --version 2>/dev/null | grep -oE '[0-9]+\.[0-9]+(\.[0-9]+)*' | head -n 1
}

if [ ! -x "${ACME_SH}" ] || [ "$(installed_version)" != "v${ACME_VERSION}" ]; then
    mkdir -p "${ACME_TMP}" "${ACME_DIR}"
    curl -fsSL https://get.acme.sh -o "${ACME_TMP}/get-acme.sh"
    sh "${ACME_TMP}/get-acme.sh" email="${EMAIL}" --home "${ACME_DIR}" --nocron --no-profile
    rm -rf "${ACME_TMP}"
fi

echo "acme.sh version: $(installed_version)"


# ==========================================
#          EXÉCUTION ET DÉPLOIEMENT
# ==========================================

rc=0

# 4. Demande du certificat avec la liste générée
"${ACME_SH}" --home "${ACME_DIR}" --log --issue --server letsencrypt --dns dns_infomaniak --keylength ec-256 ${ACME_ARGS} || rc=$?

if [ "$rc" -eq 2 ]; then
    echo "Certificate not due for renewal, nothing to deploy."
    
    curl -fsS -m 10 --retry 5 "$HC_URL" > /dev/null
    exit 0
elif [ "$rc" -ne 0 ]; then
    echo "Issue failed (code ${rc})." >&2
    
    curl -fsS -m 10 --retry 5 "$HC_URL/$rc" > /dev/null
    exit 1
fi

# 5. Déploiement via le hook officiel sécurisé (avec l'admin éphémère)
"${ACME_SH}" --home "${ACME_DIR}" --deploy --insecure --ecc -d "${FIRST_SUBDOMAIN}" --deploy-hook synology_dsm


# 6. Vérification OTP
EXPECTED="user"   # your normal setting, verify with the command below
CURRENT="$(synowebapi --exec api=SYNO.Core.OTP.EnforcePolicy version=1 method=get 2>/dev/null \
  | grep -o '"otp_enforce_option"[[:space:]]*:[[:space:]]*"[a-z_]*"' \
  | sed 's/.*:[[:space:]]*"\(.*\)"/\1/')"

if [ "${CURRENT}" != "${EXPECTED}" ]; then
    MSG="2FA policy is '${CURRENT:-unknown}', expected '${EXPECTED}'"
    echo "ALERT: ${MSG}" >&2

    curl -fsS -m 10 --retry 5 "$HC_URL/fail" > /dev/null
    exit 1
fi

echo "2FA policy OK (${CURRENT})"

curl -fsS -m 10 --retry 5 "$HC_URL" > /dev/null
