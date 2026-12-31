/*================================================================================

	--------------------------
	-*- [ZP] Item Rules -*-
	--------------------------

	TiG notes:
	- One flare per player and round.
	- No guns before the zombies appear (the owner).
	- The first zombies start with a free infection bomb.
	- Leaders and Supporters pay nothing for guns, ammo and ice bombs. The Dockerfile
	  makes ZP's cost checks ask tig_buys_free.

================================================================================*/

#include <amxmodx>
#include <zp50_core>
#include <zp50_items>
#include <zp50_gamemodes>
#include <zp50_class_human>

native tig_is_leader(id) // zp50_leader_weapons

new const g_free_name[][] = { "Ice Bomb", "Famas", "Galil", "M3", "XM1014", "M249", "G3SG1", "SG550", "AWP" }

new g_flare, g_bomb, g_supporter
new g_free[sizeof g_free_name]
new bool:g_flare_bought[33]

public plugin_init()
{
	register_plugin("[ZP] Item Rules", "1.0", "TIG")
	register_event("HLTV", "round_start", "a", "1=0", "2=0")
}

public plugin_natives() register_native("tig_buys_free", "native_buys_free")

// itemid -1 is ammo
public native_buys_free(plugin, params)
{
	new id = get_param(1), itemid = get_param(2)
	if (!is_user_alive(id) || zp_core_is_zombie(id))
		return false
	if (!tig_is_leader(id) && zp_class_human_get_current(id) != g_supporter)
		return false

	for (new i = 0; i < sizeof g_free; i++)
	{
		if (itemid == g_free[i])
			return true
	}
	return itemid == -1
}

public plugin_cfg()
{
	g_supporter = zp_class_human_get_id("特種部隊 Supporter")
	for (new i = 0; i < sizeof g_free; i++)
	{
		g_free[i] = zp_items_get_id(g_free_name[i])
		if (g_free[i] == ZP_INVALID_ITEM)
			log_error(AMX_ERR_NOTFOUND, "%s item not found", g_free_name[i])
	}

	g_flare = zp_items_get_id("Flare")
	g_bomb = zp_items_get_id("Infection Bomb")
	if (g_flare == ZP_INVALID_ITEM || g_bomb == ZP_INVALID_ITEM)
		log_error(AMX_ERR_NOTFOUND, "Flare or Infection Bomb item not found")
}

public round_start() arrayset(g_flare_bought, false, sizeof g_flare_bought)
public client_putinserver(id) g_flare_bought[id] = false

public zp_fw_items_select_pre(id, itemid, ignorecost)
{
	// The first one is the Ice Bomb, the rest are guns
	for (new i = 1; i < sizeof g_free && zp_gamemodes_get_current() == ZP_NO_GAME_MODE; i++)
	{
		if (itemid == g_free[i])
			return ZP_ITEM_NOT_AVAILABLE
	}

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
