#!/bin/sh

# Note: this script requires
# - Rsync to be enabled on target NAS
# - Check 'Enable rsync account'
# - Add the user + setup a password in 'Edit Rsync account'
# - User should have permissions on destination shared folder + Rsync application
# - Firewall / Tailscale shoud accept traffic on port 873


HC_URL="https://hc-ping.com/15127c8d-519b-4cb9-b8bf-8ab41a4c42c7"

curl -fsS -m 10 --retry 5 "$HC_URL/start" > /dev/null


rsync -rltv --delete \
  --password-file=/volume1/admin/scripts/synobackup/rsync_synobackup/.rsync_synobackup.pass \
  --exclude="**/rsync_synobackup/" \
  --exclude="@eaDir/" \
  --exclude="#recycle/" \
  /volume1/admin/scripts/synobackup/ \
  backup@100.103.82.72::admin/


status=$?
curl -fsS -m 10 --retry 5 "$HC_URL/$status" > /dev/null
exit "$status"