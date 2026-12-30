#!/bin/sh
# Entrypoint for the TIG CS1.6 HLDS container.
# Honors MAP / MAXPLAYERS / SV_LAN env vars (overridable at `docker run`/compose time).
set -e

MAP="${MAP:-de_dust2}"
MAXPLAYERS="${MAXPLAYERS:-32}"
SV_LAN="${SV_LAN:-1}"

LAN_FLAG=""
[ "$SV_LAN" = "1" ] && LAN_FLAG="+sv_lan 1"

# Goes through a quoted cfg because "//" on the command line is parsed as a comment.
printf 'sv_downloadurl "%s"\n' "${FASTDL_URL:-}" > cstrike/fastdl.cfg

exec ./hlds_run \
    -game cstrike \
    -dll addons/metamod/dlls/metamod.so \
    +exec fastdl.cfg \
    +maxplayers "$MAXPLAYERS" \
    +map "$MAP" \
    $LAN_FLAG \
    -insecure \
    "$@"
