#!/bin/sh

CONTAINER_NAME=airconnect-airconnect-1

echo "Stopping Airconnect container..."
synowebapi --exec api=SYNO.Docker.Container method="stop" version=1 name="\"$CONTAINER_NAME\""
    
sleep 15
    
echo "Starting Airconnect container..."
synowebapi --exec api=SYNO.Docker.Container method="start" version=1 name="\"$CONTAINER_NAME\""