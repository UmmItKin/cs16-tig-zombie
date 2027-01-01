# TIG CS1.6 server: HLDS + Metamod-r 1.3 + AMXX 1.9.0 + Zombie Plague 5.0 patched + TIG overlay.
# Downloaded: base images, apt packages and HLDS (Steam), all in cached layers. The rest comes from vendor/.

# FastDL web root: custom content only, never configs. Clients fetch it through sv_downloadurl.
FROM nginx:alpine AS fastdl
COPY vendor/zp_resources.zip /tmp/
RUN cd /usr/share/nginx/html && rm -f *.html && unzip -qo /tmp/zp_resources.zip && rm /tmp/zp_resources.zip
COPY cstrike/models/ /usr/share/nginx/html/models/
COPY cstrike/sound/ /usr/share/nginx/html/sound/
COPY cstrike/sprites/ /usr/share/nginx/html/sprites/
COPY cstrike/gfx/ /usr/share/nginx/html/gfx/
COPY cstrike/maps/ /usr/share/nginx/html/maps/
COPY cstrike/*.wad /usr/share/nginx/html/
RUN chmod -R a+rX /usr/share/nginx/html

FROM cm2network/steamcmd:steam AS server

ENV HLDS_DIR=${HOMEDIR}/hlds

USER root
RUN dpkg --add-architecture i386 \
 && apt-get update \
 && apt-get install -y --no-install-recommends lib32stdc++6 libc6-i386 unzip \
 && rm -rf /var/lib/apt/lists/*
USER steam

# 1. HLDS + cstrike. steam_legacy: the game data of AMXX 1.9 predates the 2023 anniversary engine.
#    App 90 usually needs several passes before every depot is complete.
RUN for i in 1 2 3 4 5 6; do \
        ${STEAMCMDDIR}/steamcmd.sh \
            +force_install_dir ${HLDS_DIR} \
            +login anonymous \
            +app_set_config 90 mod cstrike \
            +app_update 90 -beta steam_legacy validate \
            +quit && break; \
    done; \
    test -x ${HLDS_DIR}/hlds_linux && test -f ${HLDS_DIR}/cstrike/dlls/cs.so

# 2. AMXX (compiler, core and modules), then Metamod-r and the Zombie Plague base.
#    metamod_i386.so gets another name: the steam_legacy engine crashes on "_i386.so" after -dll.
COPY --chown=steam:steam vendor/*.tar.gz vendor/*.zip /tmp/mods/
RUN cd ${HLDS_DIR}/cstrike \
 && for f in /tmp/mods/*.tar.gz; do tar xzf "$f" || exit 1; done \
 && for f in /tmp/mods/*.zip; do unzip -qo "$f" || exit 1; done \
 && rm -r example_plugin sdk \
 && mv addons/metamod/metamod_i386.so addons/metamod/metamod.so \
 && sed -i -E '/^(AMMO_PACKS|NOT_ENOUGH_AMMO)/s/ammo packs|彈藥包|弹药袋/SP/I' addons/amxmodx/data/lang/zombie_plague.txt \
 && sed -i -E 's/^WIN_HUMAN = .*/WIN_HUMAN = Survivor Win/; s/^NOTICE_NEMESIS = .*/NOTICE_NEMESIS = Nemesis Detected/' addons/amxmodx/data/lang/zombie_plague.txt \
 && sed -i 's/ , "urban" }/ }/' addons/amxmodx/scripting/zp50/zp50_class_human_classic.sma \
 && ! grep -q '"urban"' addons/amxmodx/scripting/zp50/zp50_class_human_classic.sma \
 && sed -i 's/set_hudmessage(0, 0, 200, HUD_EVENT_X/set_hudmessage(0, 200, 0, HUD_EVENT_X/' addons/amxmodx/scripting/zp50/zp50_team_scoring.sma \
 && sed -i -e 's/zp_items_get_cost(itemid)/(tig_buys_free(id, itemid) ? 0 : &)/' -e 's/get_pcvar_num(cvar_buy_ammo_cost_ammopacks)/(tig_buys_free(id, -1) ? 0 : &)/' \
        -e 's/^#include <zp50_ammopacks>/&\nnative tig_buys_free(id, itemid)/' addons/amxmodx/scripting/zp50/zp50_items_ammopacks.sma addons/amxmodx/scripting/zp50/zp50_buy_zones.sma \
 && [ "$(cat addons/amxmodx/scripting/zp50/zp50_items_ammopacks.sma addons/amxmodx/scripting/zp50/zp50_buy_zones.sma | grep -c 'tig_buys_free')" = 7 ] \
 && sed -i -e 's/zp_class_nemesis_get(ID_NIGHTVISION)/(& || tig_zombie_stage_get(ID_NIGHTVISION))/' -e 's/get_pcvar_num(cvar_nvision_nemesis_color_B)/(zp_class_nemesis_get(ID_NIGHTVISION) ? & : 150)/' \
        -e 's/^#include <zp50_core>/&\nnative tig_zombie_stage_get(id)/' addons/amxmodx/scripting/zp50/zp50_nightvision.sma \
 && [ "$(grep -cE 'tig_zombie_stage_get|\? .* : 150' addons/amxmodx/scripting/zp50/zp50_nightvision.sma)" = 3 ] \
 && sed -i -e 's/^\tif (get_pcvar_num(cvar_buy_custom_primary))/\tflag_unset(g_CanBuyPrimary, id)\n&/' -e 's/^\tif (LibraryExists(LIBRARY_SURVIVOR, LibType_Library) && zp_class_survivor_get(id))/\tif (tig_has_loadout(id) || zp_class_survivor_get(id))/' \
        -e 's/^#include <zp50_core>/&\nnative tig_has_loadout(id)/' addons/amxmodx/scripting/zp50/zp50_buy_menus.sma \
 && [ "$(grep -cE 'flag_unset\(g_CanBuyPrimary, id\)|tig_has_loadout' addons/amxmodx/scripting/zp50/zp50_buy_menus.sma)" = 5 ] \
 && sed -i -E '/^amx_(scrollmsg|imessage) /d' addons/amxmodx/configs/amxx.cfg \
 && sed -i 's/^hostname .*/hostname "[TiGservers.com] CS1.6 #11 喪屍場"/' server.cfg \
 && grep -q '^hostname "\[TiG' server.cfg && ! grep -qE '^amx_(scrollmsg|imessage)' addons/amxmodx/configs/amxx.cfg \
 && echo 'linux addons/amxmodx/dlls/amxmodx_mm_i386.so' > addons/metamod/plugins.ini

# 3. YaPB bots: 10 of them, no chat, voice chatter or radio. ZP removes the map objectives, so ignore those too.
#    They also shoot glass of up to 1000 HP out of their way: zm_long_jump pens them in with 600.
#    ADD keeps the archive's owner, hence the chown. The archive has train as an empty file, but YaPB saves into it.
ADD vendor/yapb-4.4.957-linux.tar.xz ${HLDS_DIR}/cstrike/
USER root
RUN cd ${HLDS_DIR}/cstrike/addons \
 && rm yapb/data/train && mkdir yapb/data/train \
 && chown -R steam:steam . \
 && install -d -o steam -g steam /vault \
 && ln -s /vault amxmodx/data/vault \
 && echo 'linux addons/yapb/bin/yapb.so' >> metamod/plugins.ini \
 && sed -i -E 's/^(yb_quota) .*/\1 "10"/; s/^(yb_radio_mode|yb_chat) .*/\1 "0"/; s/^(yb_ignore_objectives) .*/\1 "1"/; s/^(yb_breakable_health_limit) .*/\1 "1000"/' yapb/conf/yapb.cfg \
 && [ "$(grep -cE '^yb_(quota "10"|radio_mode "0"|chat "0"|ignore_objectives "1"|breakable_health_limit "1000")' yapb/conf/yapb.cfg)" = 5 ]
USER steam

# 4. TIG files go on last, so they win over every stock one.
COPY --chown=steam:steam cstrike/ ${HLDS_DIR}/cstrike/

# 5. Compile every plugin in the load list; a TIG .sma overrides the ZP one of the same name.
#    After an error amxxpc still exits 0 and writes a broken .amxx, so read its log too.
RUN cd ${HLDS_DIR}/cstrike/addons/amxmodx/scripting \
 && chmod +x amxxpc \
 && for p in $(sed -nE 's/^([A-Za-z0-9_]+)\.amxx.*/\1/p' ../configs/plugins-zp50_ammopacks.ini); do \
        src=$p.sma; [ -f "$src" ] || src=zp50/$p.sma; \
        ./amxxpc "$src" -iinclude -o../plugins/$p.amxx > /tmp/amxxpc.log 2>&1; \
        [ -f ../plugins/$p.amxx ] && ! grep -q ' error [0-9]' /tmp/amxxpc.log || { echo "FAILED: $src"; cat /tmp/amxxpc.log; exit 1; }; \
    done

# HLDS wants a TTY for its console: use `docker run -it` or compose `tty: true`.
COPY --chown=steam:steam docker-entrypoint.sh ${HLDS_DIR}/docker-entrypoint.sh
RUN chmod +x ${HLDS_DIR}/docker-entrypoint.sh

# amxmodx_mm needs an executable stack, which glibc >= 2.41 refuses to dlopen by default
# (Metamod then only shows "badf" and the server runs as plain CS).
ENV GLIBC_TUNABLES=glibc.rtld.execstack=2

WORKDIR ${HLDS_DIR}
EXPOSE 27015/udp 27015/tcp

ENTRYPOINT ["./docker-entrypoint.sh"]
