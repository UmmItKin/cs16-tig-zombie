# The server image under test plus the driver plugin. Nothing of the server itself is changed.
ARG BASE
FROM $BASE
COPY tig_drive.sma cstrike/addons/amxmodx/scripting/
RUN cd cstrike/addons/amxmodx/scripting \
 && ./amxxpc tig_drive.sma -iinclude -o../plugins/tig_drive.amxx > /tmp/drive.log 2>&1; \
    if [ ! -f ../plugins/tig_drive.amxx ] || grep -qE ' (error|warning) [0-9]' /tmp/drive.log; then cat /tmp/drive.log; exit 1; fi; \
    echo 'tig_drive.amxx debug' > ../configs/plugins-drive.ini
