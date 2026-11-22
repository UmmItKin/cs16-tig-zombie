# TIG CS1.6 server (stock HLDS + classic Metamod 1.21.1-am + AMXX 1.8.2).
# All mods are pre-extracted into the repo's cstrike/ and COPY'd in.
# The only network step is HLDS itself via SteamCMD.
FROM cm2network/steamcmd:steam

ARG MAP=de_dust2
ARG MAXPLAYERS=32
ARG SV_LAN=1

ENV HLDS_DIR=/home/steam/hlds \
    CSTRIKE_DIR=/home/steam/hlds/cstrike \
    MAP=${MAP} \
    MAXPLAYERS=${MAXPLAYERS} \
    SV_LAN=${SV_LAN}

USER root
RUN dpkg --add-architecture i386 \
 && apt-get update \
 && apt-get install -y --no-install-recommends lib32stdc++6 libc6-i386 \
 && rm -rf /var/lib/apt/lists/*
USER steam

# 1. Stock HLDS via SteamCMD (app id 90, cstrike mod).
RUN /home/steam/steamcmd/steamcmd.sh \
        +force_install_dir ${HLDS_DIR} \
        +login anonymous \
        +app_set_config 90 mod cstrike \
        +app_update 90 validate \
        +quit

# 2. Drop mods + TIG customizations onto cstrike.
#    liblist.gam -> metamod (addons/metamod/dlls/metamod.so);
#    addons/metamod/plugins.ini -> AMXX (addons/amxmodx/dlls/amxmodx_mm_i386.so).
COPY --chown=steam:steam cstrike/ ${CSTRIKE_DIR}/

# HLDS wants a TTY for its console — run with `docker run -it` or compose `tty: true`.
COPY --chown=steam:steam docker-entrypoint.sh ${HLDS_DIR}/docker-entrypoint.sh
RUN chmod +x ${HLDS_DIR}/docker-entrypoint.sh

WORKDIR ${HLDS_DIR}
EXPOSE 27015/udp 27015/tcp

ENTRYPOINT ["./docker-entrypoint.sh"]
