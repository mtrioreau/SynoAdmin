#!/bin/sh

HC_URL="https://hc-ping.com/aa872e88-2958-4e54-98be-2400a840046b"

curl -fsS -m 10 --retry 5 "$HC_URL/start" > /dev/null


CONF_FILE=/volume1/admin/shutdown_after_backup/conf/shutdown_after_backup.conf
START=`date +%s`

#----------------------------------------------------------------------------#

if [ -f $CONF_FILE ];
	then 
		echo ""
		echo "Configuration file found ($CONF_FILE)"
		source $CONF_FILE
		
		if [ $ENABLED -eq 1 ]; 
			then
				echo "> Automatic shutdown enabled, continuing..."
				echo "> Waiting for $WAIT_FOR completion"
			else
				echo "> Automatic shutdown NOT enabled, exiting..."
				JSON="{'%SCHEDULED_TIME%':'`date +%d/%m/%Y`','%REASON%':'Le fichier de configuration ($CONF_FILE) contient la valeur 0','%REASON_EXPLANATION%':''}"
				/usr/syno/bin/synonotify SchedulePoweroffFail "$JSON"
				
				curl -fsS -m 10 --retry 5 "$HC_URL/1" > /dev/null
				
				exit 1
		fi
	else
	    echo "> Configuration file ($CONF_FILE) NOT found, exiting..."
		JSON="{'%SCHEDULED_TIME%':'`date +%d/%m/%Y`','%REASON%':'Fichier de configuration ($CONF_FILE) introuvable','%REASON_EXPLANATION%':''}"
		/usr/syno/bin/synonotify SchedulePoweroffFail "$JSON"
		
		curl -fsS -m 10 --retry 5 "$HC_URL/2" > /dev/null
		
		exit 2
fi

echo ""
echo "Monitoring file: $LOG_FILE"

while [ $(($START + $RUNNING_TIME)) -gt `date +%s` ]
do

	if egrep -q "$REGEX" $LOG_FILE;
	then
		echo "> log found, shutting down..."
		echo "-----"
		cat $LOG_FILE | grep $DATE
		echo "-----"
		(sleep 30; poweroff) &
		
		curl -fsS -m 10 --retry 5 "$HC_URL" > /dev/null
		
		exit 0
	else
		echo "> log not found, waiting $WAIT_TIME seconds..."
	fi
	
	sleep $WAIT_TIME
	
done

echo ""
echo "Pas de message de log de fin de backup"
echo "-----"
tail -20 $LOG_FILE
echo "-----"

JSON="{'%SCHEDULED_TIME%':'`date +%d/%m/%Y`','%REASON%':'Pas de message de log de fin de backup ($LOG_FILE)','%REASON_EXPLANATION%':'\n\n-----\n`cat $LOG_FILE | grep $DATE`\n-----'}"
/usr/syno/bin/synonotify SchedulePoweroffFail "$JSON"

curl -fsS -m 10 --retry 5 "$HC_URL/3" > /dev/null

exit 3			
