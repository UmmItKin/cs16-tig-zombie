/*================================================================================

	-------------------------------------------
	-*- [ZP] Class Banner, Aim Name, Spectator Logo -*-
	-------------------------------------------

	The parts of the reference trailer's screen that belong to no other plugin:
	the red class name at the top center ("免疫者 Leader", "G-virus Monster"),
	the green name of the player under the crosshair, and the TIG logo in the
	corner while spectating. Replaces ZP's own HUD info line.

	The banner is a director HUD message: normal ones have only 4 channels.

================================================================================*/

#include <amxmodx>
#include <engine>
#include <zp50_core>
#include <zp50_class_human>
#include <zp50_class_zombie>
#include <zp50_class_nemesis>
#include <zp50_class_survivor>
#include <zp50_gamemodes>

#define DRC_CMD_BANNER 9 // hltv.h

new const LOGO[] = "gfx/tig/logo.tga"

native tig_zombie_stage_get(id) // zp50_zombie_stages
native tig_nemesis_ap(id)       // zp50_nemesis_moves
native tig_special_get(id)      // zp50_special_zombies
native tig_nemesis_rockets(id)

new g_hud_aim

public plugin_precache()
{
	precache_generic(LOGO)
}

public plugin_init()
{
	register_plugin("[ZP] Class Banner", "1.0", "TIG")

	register_event("StatusValue", "show_aim_name", "be", "1=2", "2!0")

	set_task(1.0, "show_banners", 0, "", 0, "b")

	g_hud_aim = CreateHudSyncObj()
}

public show_banners()
{
	// Nobody has a class before the zombies appear
	if (zp_gamemodes_get_current() == ZP_NO_GAME_MODE)
		return

	new players[32], num
	get_players(players, num, "ac") // no bots

	for (new i = 0; i < num; i++)
		show_banner(players[i])
}

public client_putinserver(id)
{
	if (!is_user_bot(id))
		set_task(3.0, "send_logo", id)
}

public client_disconnected(id) remove_task(id)

public send_logo(id)
{
	message_begin(MSG_ONE, SVC_DIRECTOR, _, id)
	write_byte(sizeof LOGO + 1) // command byte + text + zero
	write_byte(DRC_CMD_BANNER)
	write_string(LOGO)
	message_end()
}

public show_aim_name(id)
{
	new name[32], target = read_data(2)
	if (!is_user_connected(target))
		return

	get_user_name(target, name, charsmax(name))
	set_hudmessage(0, 255, 0, -1.0, 0.61, 0, 0.0, 1.0, 0.0, 0.5)
	ShowSyncHudMsg(id, g_hud_aim, "%s", name)
}

show_banner(viewer)
{
	new id = is_user_alive(viewer) ? viewer : entity_get_int(viewer, EV_INT_iuser2)
	if (!is_user_alive(id))
		return

	new name[64], stage = tig_zombie_stage_get(id)

	if (zp_class_nemesis_get(id))
		formatex(name, charsmax(name), "Nemesis N-%d^nAP: %d/1000 | RPG: %d", stage, tig_nemesis_ap(id), tig_nemesis_rockets(id))
	else if (zp_class_survivor_get(id))
		copy(name, charsmax(name), "Survivor")
	else if (stage)
		formatex(name, charsmax(name), "G-virus Monster^nG-%d", stage)
	else if (zp_core_is_zombie(id))
	{
		zp_class_zombie_get_name(zp_class_zombie_get_current(id), name, charsmax(name))
		if (tig_special_get(id) == 2)
			format(name, charsmax(name), "%s^nAP: %d/500", name, tig_nemesis_ap(id))
	}
	else
		zp_class_human_get_name(zp_class_human_get_current(id), name, charsmax(name))

	set_dhudmessage(255, 0, stage && !zp_class_nemesis_get(id) ? 255 : 0, -1.0, id == viewer ? 0.05 : 0.12, 0, 0.0, 1.0, 0.0, 0.0)
	show_dhudmessage(viewer, "%s", name)
}
