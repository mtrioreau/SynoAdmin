#!/bin/sh

HC_URL="https://hc-ping.com/33b6a49e-e89b-44ad-b281-a6b075dad659"

curl -fsS -m 10 --retry 5 "$HC_URL/start" > /dev/null


docker run \
    --rm \
    --name rclone-sync \
    --volume /volume1/docker/scripts/rclone/conf:/config/rclone \
    --volume /volume1/photo:/data/photo:ro \
    rclone/rclone \
    sync /data/ aws-s3-glacier-ir-sync-crypt: \
    --filter-from /config/rclone/filter.conf \
    --filter-from /config/rclone/filter-sync.conf \
    --fast-list \
    --transfers 4 \
    --max-transfer 5G --cutoff-mode=cautious \
    --s3-chunk-size 100M \
    --s3-upload-concurrency 4 \
    -v
    

status=$?
curl -fsS -m 10 --retry 5 "$HC_URL/$status" > /dev/null
exit "$status"