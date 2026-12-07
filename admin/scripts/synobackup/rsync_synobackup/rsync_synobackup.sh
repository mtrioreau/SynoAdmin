#!/bin/sh

HC_URL="https://hc-ping.com/15127c8d-519b-4cb9-b8bf-8ab41a4c42c7"

curl -fsS -m 10 --retry 5 "$HC_URL/start" > /dev/null


rsync -av --delete \
  --password-file=/volume1/admin/scripts/synobackup/rsync_synobackup/.rsync_synobackup.pass \
  --exclude="**/rsync_synobackup/" \
  /volume1/admin/scripts/synobackup/ \
  backup@100.103.82.72::admin/


status=$?
curl -fsS -m 10 --retry 5 "$HC_URL/$status" > /dev/null
exit "$status"