/*================================================================================

	------------------------------
	-*- [ZP] Nemesis and G Music -*-
	------------------------------

	Every N and G stage has its own music, from the old TiG collection. The other
	modes use zp50_ambience_sounds. Rounds that become Nemesis or G first show
	"Resident evil !!!" (TiG notes).

================================================================================*/

#include <amxmodx>
#include <zp50_class_nemesis>
#include <zp50_gamemodes>

new const g_music_n[][] = {
	"sound/zombie_plague/TIG_SOUND/nemesis_detected.mp3",
	"sound/zombie_plague/TIG_SOUND/nemesis_2nd_music001.mp3"
}
new const g_music_g[][] = {
	"sound/zombie_plague/TIG_SOUND/gmonster_detected.mp3",
	"sound/zombie_plague/TIG_SOUND/G-2.mp3",
	"sound/zombie_plague/TIG_SOUND/G_3.mp3"
}

public plugin_precache()
{
	new i
	for (i = 0; i < sizeof g_music_n; i++) precache_generic(g_music_n[i])
	for (i = 0; i < sizeof g_music_g; i++) precache_generic(g_music_g[i])
}

public plugin_init() register_plugin("[ZP] Stage Music", "1.0", "TIG")

public zp_fw_gamemodes_choose_post(mode, target)
{
	new bool:nemesis = mode == zp_gamemodes_get_id("Nemesis Mode")
	if (!nemesis && mode != zp_gamemodes_get_id("G-Monster"))
		return

	set_hudmessage(255, 0, nemesis ? 0 : 255, -1.0, 0.17, 1, 0.0, 5.0, 1.0, 1.0, -1)
	show_hudmessage(0, "Resident evil !!!")
}

// Fired by zp50_zombie_stages
public tig_fw_zombie_stage(id, stage)
{
	if (zp_class_nemesis_get(id))
		client_cmd(0, "mp3 loop %s", g_music_n[min(stage, sizeof g_music_n) - 1])
	else
		client_cmd(0, "mp3 loop %s", g_music_g[min(stage, sizeof g_music_g) - 1])
}

public zp_fw_gamemodes_end(mode) client_cmd(0, "mp3 stop")
