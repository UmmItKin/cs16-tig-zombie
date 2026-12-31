/*================================================================================

	--------------------------
	-*- [ZP] Item Rules -*-
	--------------------------

	TiG notes: one flare per player and round, and the first zombies start with a
	free infection bomb.

================================================================================*/

#include <amxmodx>
#include <zp50_core>
#include <zp50_items>
#include <zp50_gamemodes>

new g_flare, g_bomb
new bool:g_flare_bought[33]

public plugin_init()
{
	register_plugin("[ZP] Item Rules", "1.0", "TIG")
	register_event("HLTV", "round_start", "a", "1=0", "2=0")
}

public plugin_cfg()
{
	g_flare = zp_items_get_id("Flare")
	g_bomb = zp_items_get_id("Infection Bomb")
	if (g_flare == ZP_INVALID_ITEM || g_bomb == ZP_INVALID_ITEM)
		log_error(AMX_ERR_NOTFOUND, "Flare or Infection Bomb item not found")
}

public round_start() arrayset(g_flare_bought, false, sizeof g_flare_bought)
public client_putinserver(id) g_flare_bought[id] = false

public zp_fw_items_select_pre(id, itemid, ignorecost)
{
	return itemid == g_flare && g_flare_bought[id] ? ZP_ITEM_NOT_AVAILABLE : ZP_ITEM_AVAILABLE
}

public zp_fw_items_select_post(id, itemid, ignorecost)
{
	if (itemid == g_flare)
		g_flare_bought[id] = true
}

// Only the zombies the mode itself made exist now. The bomb refuses the Nemesis and G modes.
public zp_fw_gamemodes_start(mode)
{
	new players[32], num
	get_players(players, num, "a")
	for (new i = 0; i < num; i++)
	{
		if (zp_core_is_zombie(players[i]) && zp_items_force_buy(players[i], g_bomb, true))
			engclient_cmd(players[i], "weapon_knife") // a new grenade is drawn on its own
	}
}
