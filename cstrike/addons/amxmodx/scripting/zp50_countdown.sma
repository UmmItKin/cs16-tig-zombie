/*================================================================================

	-----------------------------------
	-*- [ZP] Round Start Countdown -*-
	-----------------------------------

	Counts 10 9 8 ... 1 in the middle of the screen until the game mode starts, with
	the words and color of an old TiG screenshot.
	Everybody can move meanwhile: mp_freezetime is 0. The first number is
	zp_gamemode_delay, both are in zombieplague.cfg.

================================================================================*/

#include <amxmodx>
#include <zp50_gamemodes>

#define TASK_COUNT 1

new g_left, cvar_delay

public plugin_init()
{
	register_plugin("[ZP] Round Start Countdown", "1.0", "TIG")
	register_event("HLTV", "round_start", "a", "1=0", "2=0")
	cvar_delay = get_cvar_pointer("zp_gamemode_delay")
}

public round_start()
{
	g_left = get_pcvar_num(cvar_delay)
	remove_task(TASK_COUNT)
	set_task(1.0, "count", TASK_COUNT, _, _, "b")
	count()
}

public count()
{
	if (g_left <= 0)
	{
		remove_task(TASK_COUNT)
		return
	}

	set_dhudmessage(255, 160, 0, -1.0, 0.35, 0, 0.0, 0.9, 0.0, 0.1)
	show_dhudmessage(0, "喪屍在 %d 秒後出現", g_left--)
}

// Also when an admin starts a mode early
public zp_fw_gamemodes_start(game_mode_id) remove_task(TASK_COUNT)
