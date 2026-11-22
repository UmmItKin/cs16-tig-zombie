#!/bin/sh
# Entrypoint for the TIG CS1.6 HLDS container.
# Honors MAP / MAXPLAYERS / SV_LAN env vars (overridable at `docker run`/compose time).
set -e

MAP="${MAP:-de_dust2}"
MAXPLAYERS="${MAXPLAYERS:-32}"
SV_LAN="${SV_LAN:-1}"

LAN_FLAG=""
[ "$SV_LAN" = "1" ] && LAN_FLAG="+sv_lan 1"

exec ./hlds_run \
    -game cstrike \
    +maxplayers "$MAXPLAYERS" \
    +map "$MAP" \
    $LAN_FLAG \
    -insecure \
    "$@"
