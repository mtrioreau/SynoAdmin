#!/bin/sh

rsync -av --delete \
  --password-file=/volume1/admin/scripts/synobackup/rsync_synobackup/.rsync_synobackup.pass \
  --exclude="**/rsync_synobackup/" \
  /volume1/admin/scripts/synobackup/ \
  backup@100.103.82.72::admin/