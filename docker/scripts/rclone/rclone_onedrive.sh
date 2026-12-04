#!/bin/sh

HC_URL="https://hc-ping.com/d6788fd8-35cd-4c7e-b46b-de583e83ef52"

curl -fsS -m 10 --retry 5 "$HC_URL/start" > /dev/null

(
    set -e
    
    echo "========== Clément =========="
    echo
    
    docker run \
        --rm \
        --name rclone-onedrive-clement \
        --volume /volume1/docker/scripts/rclone/conf:/config/rclone \
        --volume /volume1/backup_cloud/onedrive:/data/onedrive \
        rclone/rclone \
        sync microsoft-onedrive-clement: /data/onedrive/clement \
        --filter-from /config/rclone/filter-onedrive.conf \
        --fast-list \
        -v
    
    echo
    echo "========== Maxime =========="
    echo
    
    docker run \
        --rm \
        --name rclone-onedrive-maxime \
        --volume /volume1/docker/scripts/rclone/conf:/config/rclone \
        --volume /volume1/backup_cloud/onedrive:/data/onedrive \
        rclone/rclone \
        sync microsoft-onedrive-maxime: /data/onedrive/maxime \
        --filter-from /config/rclone/filter-onedrive.conf \
        --fast-list \
        -v
)

status=$?
curl -fsS -m 10 --retry 5 "$HC_URL/$status" > /dev/null
exit "$status"