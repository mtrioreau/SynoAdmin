#!/bin/sh

HC_URL="https://hc-ping.com/3572246e-15d9-4549-b2a1-2a5707f83ed6"

curl -fsS -m 10 --retry 5 "$HC_URL/start" > /dev/null


docker run \
    --rm \
    --name rclone-archive \
    --volume /volume1/docker/scripts/rclone/conf:/config/rclone \
    --volume /volume1/lightroom:/data/lightroom:ro \
    --volume /volume1/music:/data/music:ro \
    --volume /volume1/photo:/data/photo:ro \
    --volume /volume1/video:/data/video:ro \
    rclone/rclone \
    copy /data/ aws-s3-deep-archive-backup-crypt: \
    --filter-from /config/rclone/filter.conf \
    --filter-from /config/rclone/filter-archive.conf \
    --immutable \
    --size-only \
    --fast-list \
    --transfers 4 \
    --max-transfer 15G --cutoff-mode=cautious \
    --s3-no-check-bucket \
    --s3-chunk-size 100M \
    --s3-upload-concurrency 4 \
    -v
    
    
status=$?
curl -fsS -m 10 --retry 5 "$HC_URL/$status" > /dev/null
exit "$status"