#!/bin/bash

LOG_FILE=/volume1/@appdata/HyperBackup/log/synolog/synobackup.log
TASKS="Archive Backup"

DESTINATAIRE="mtrioreau@gmail.com"
EXPEDITEUR=$(grep 'smtp_from_mail' /usr/syno/etc/synosmtp.conf | cut -d '=' -f2 | tr -d '"')
SUJET="Integrity checks report"

TODAY="$(date '+%Y/%m/%d')"

# Prints the integrity report for one task
integrity_report() {
  awk -F'\t' -v task="$1" -v today="$TODAY" '
    # Number of days since a fixed origin, for a "YYYY/MM/DD..." string
    function days(s, a, y, m, d, era, yoe, mp, doy) {
      split(s, a, "[/ ]")
      y = a[1] + 0; m = a[2] + 0; d = a[3] + 0
      if (m <= 2) y--
      era = int(y / 400)
      yoe = y - era * 400
      mp = (m > 2) ? m - 3 : m + 9
      doy = int((153 * mp + 2) / 5) + d - 1
      return era * 146097 + yoe * 365 + int(yoe / 4) - int(yoe / 100) + doy
    }

    BEGIN {
      tag = "[" task "] Data integrity check finished"
      count = 0
    }

    # Field 2 = date/time, field 4 = message (tab-separated log)
    index($4, tag) {
      if (index($4, "100.0% checked already")) {
        # New reference point: reset the list of later checks
        last = $2
        count = 0
        found = 1
        next
      }
      if (found) {
        # Extract "802.3" and "66.8" from the message
        gb =  $4; sub(/ GB.*/, "", gb);                sub(/.*\] Data integrity check finished\. /, "", gb)
        tot = $4; sub(/ GB data in total.*/, "", tot); sub(/.*\(/, "", tot)
        pct = $4; sub(/.*accounting for /, "", pct);   sub(/%.*/, "", pct)
        since[count++] = $2 ": " sprintf("%5.1f%", pct) " (" sprintf("%4d", int(gb)) " / " sprintf("%4d", int(tot)) " GB)"
      }
    }

    END {
      if (!found) {
        print "Last 100% none found"
        exit
      }
      n = days(today) - days(last)
      if (n == 0) age = "today"
      else age = "-" n " " (n > 1 ? "days" : "day")
      print last ": 100.0% (" age ")"

      if (count == 0) {
        print "No other checks"
      } else {
        for (i = 0; i < count; i++) print since[i]
      }
    }
  ' "$LOG_FILE"
}

# Build the full report
REPORT=""
for TASK in $TASKS; do
  REPORT="$REPORT===== $TASK =====
$(integrity_report "$TASK")


"
done


# Send email 
{
  echo "To: $DESTINATAIRE"
  echo "From: $EXPEDITEUR"
  echo "Subject: $SUJET"
  echo "MIME-Version: 1.0"
  echo "Content-Type: text/html; charset=UTF-8"
  echo ""
  echo "<html><body><pre style='font-size: 12px'><code>"
  echo "$REPORT"
  echo "</code></pre></body></html>"
} | ssmtp "$DESTINATAIRE"