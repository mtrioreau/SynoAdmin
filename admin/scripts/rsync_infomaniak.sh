#!/bin/sh

HC_URL="https://hc-ping.com/67ae298d-66ca-41d1-931c-33e8c39e8b0c"

curl -fsS -m 10 --retry 5 "$HC_URL/start" > /dev/null

SERVER=2i0jb.ftp.infomaniak.com
USER=2i0jb_mathieu_admin
SOURCE=./sites/

TARGET=/volume1/backup_web/2i0jb.ftp.infomaniak.com/
LOGDIR=/volume1/backup_web/logs/
LOGFILE=${LOGDIR}2i0jb_ftp_infomaniak_com_`date +"%Y-%m-%d"`.log

START=$(date -u +"%s")

echo ""
echo "====================================="
echo "Infomaniak Backup `date +"%Y-%m-%d %H:%M:%S"`"
echo "====================================="

echo ""
echo "MySQL Backup:"
echo "-------------"
echo ""

ssh -o StrictHostKeyChecking=No -i /volume1/admin/ssh/id_ed25519 $USER@$SERVER "./sites/mysql_backup.sh"

echo ""
echo ""
echo "RSYNC Backup:"
echo "-------------"
echo ""

rsync -az --delete --stats --log-file=$LOGFILE -e "ssh -o StrictHostKeyChecking=No -i /volume1/admin/ssh/id_ed25519" $USER@$SERVER:$SOURCE $TARGET

status=$?
curl -fsS -m 10 --retry 5 "$HC_URL/$status" > /dev/null


find $LOGDIR -type f -mtime +30 -name '*.log' -execdir rm -- {} \;

echo ""

END=$(date -u +"%s")
DIFF=$(($END-$START))

echo $'\n'"[`date +"%H:%M:%S"`] Done in $(($DIFF / 60)) minutes and $(($DIFF % 60)) seconds"

exit "$status"