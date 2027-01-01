/*================================================================================

	---------------------------------------------------
	-*- [ZP] Round Banner, Aim Name, Spectator Logo -*-
	---------------------------------------------------

	The parts of the screen that belong to no other plugin: what kind of round it
	is at the top center (the owner; the class is in the HUD of zp50_sp_exp), the
	green name of the player under the crosshair, and the TIG logo in the
	corner while spectating (both trailer). Replaces ZP's own HUD info line.

	The banner is a director HUD message: normal ones have only 4 channels.

================================================================================*/

#include <amxmodx>
#include <zp50_gamemodes>

#define DRC_CMD_BANNER 9 // hltv.h

new const LOGO[] = "gfx/tig/logo.tga"

new g_hud_aim

public plugin_precache()
{
	precache_generic(LOGO)
}

public plugin_init()
{
	register_plugin("[ZP] Round Banner", "1.0", "TIG")

	register_event("StatusValue", "show_aim_name", "be", "1=2", "2!0")

	set_task(1.0, "show_banner", 0, "", 0, "b")

	g_hud_aim = CreateHudSyncObj()
}

public show_banner()
{
	new mode = zp_gamemodes_get_current()
	if (mode == ZP_NO_GAME_MODE)
		return

	new name[32], players[32], num
	zp_gamemodes_get_name(mode, name, charsmax(name))
	// G is purple, also together with Nemesis. Everything else is red.
	new blue = mode == zp_gamemodes_get_id("G-Monster") || mode == zp_gamemodes_get_id("NG Mode") ? 255 : 0

	get_players(players, num, "ch") // no bots
	for (new i = 0; i < num; i++)
	{
		// Spectators have a black bar there, 66 of 480 high (Spectator.res): stay below it
		set_dhudmessage(255, 0, blue, -1.0, is_user_alive(players[i]) ? 0.05 : 0.15, 0, 0.0, 1.0, 0.0, 0.0)
		show_dhudmessage(players[i], "%s", name)
	}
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
