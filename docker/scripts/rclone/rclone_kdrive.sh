#!/bin/sh

HC_URL="https://hc-ping.com/9569841b-ba17-433c-8d93-8c578f53a522"

curl -fsS -m 10 --retry 5 "$HC_URL/start" > /dev/null

(
    set -e
    
    echo "========== Common =========="
    echo
    
    docker run \
        --rm \
        --name rclone-kdrive-common \
        --volume /volume1/docker/scripts/rclone/conf:/config/rclone \
        --volume /volume1/backup_cloud/kdrive:/data/kdrive \
        rclone/rclone \
        sync infomaniak-kdrive-mathieu: /data/kdrive/common \
        --kdrive-root-folder-id common \
        --tpslimit 0.8 \
        --tpslimit-burst 1 \
        --transfers 1 \
        --checkers 2 \
        --fast-list \
        -v
    
    echo
    echo "========== Mathieu =========="
    echo
    
    docker run \
        --rm \
        --name rclone-kdrive-mathieu \
        --volume /volume1/docker/scripts/rclone/conf:/config/rclone \
        --volume /volume1/backup_cloud/kdrive:/data/kdrive \
        rclone/rclone \
        sync infomaniak-kdrive-mathieu: /data/kdrive/mathieu \
        --kdrive-root-folder-id private \
        --tpslimit 0.8 \
        --tpslimit-burst 1 \
        --transfers 1 \
        --checkers 2 \
        --fast-list \
        -v
        
    echo
    echo "========== Alice =========="
    echo    
        
    docker run \
        --rm \
        --name rclone-kdrive-alice \
        --volume /volume1/docker/scripts/rclone/conf:/config/rclone \
        --volume /volume1/backup_cloud/kdrive:/data/kdrive \
        rclone/rclone \
        sync infomaniak-kdrive-alice: /data/kdrive/alice \
        --kdrive-root-folder-id private \
        --tpslimit 0.8 \
        --tpslimit-burst 1 \
        --transfers 1 \
        --checkers 2 \
        --fast-list \
        -v
        
    echo
    echo "========== Montasport =========="
    echo    
        
    docker run \
        --rm \
        --name rclone-kdrive-montasport \
        --volume /volume1/docker/scripts/rclone/conf:/config/rclone \
        --volume /volume1/backup_cloud/kdrive:/data/kdrive \
        rclone/rclone \
        sync infomaniak-kdrive-montasport: /data/kdrive/montasport \
        --kdrive-root-folder-id common \
        --tpslimit 0.8 \
        --tpslimit-burst 1 \
        --transfers 1 \
        --checkers 2 \
        --fast-list \
        -v
)

status=$?
curl -fsS -m 10 --retry 5 "$HC_URL/$status" > /dev/null
exit "$status"