#!/bin/sh
# Update Tailscale, wait until the daemon answers, then reapply host config

HC_URL="https://hc-ping.com/acaeb73a-0250-46c1-91de-3f5891fa8621"

curl -fsS -m 10 --retry 5 "$HC_URL/start" > /dev/null


TS=/var/packages/Tailscale/target/bin/tailscale

$TS update --yes
sleep 60

# Wait up to 10 minutes for tailscaled to be back and responding
i=0
while [ $i -lt 10 ]; do
  $TS status >/dev/null 2>&1 && break
  sleep 60
  i=$((i + 1))
done

$TS configure-host
synosystemctl restart pkgctl-Tailscale.service

# Check that the TUN interface appeared, retry once otherwise
sleep 60
if ! ip link show tailscale0 >/dev/null 2>&1; then
  $TS configure-host
  synosystemctl restart pkgctl-Tailscale.service
fi

(tailscale status && ip link show tailscale0) >/dev/null 2>&1

status=$?
curl -fsS -m 10 --retry 5 "$HC_URL/$status" > /dev/null
exit "$status"