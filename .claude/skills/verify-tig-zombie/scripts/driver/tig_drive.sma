// Verification only: lets the server console act as one of the bots and read the result.
// Input goes through amxclient_cmd, so the server handles it like a command from a real client.
// tt_state and tt_menu only read. Never add a command here that sets game state.

#include <amxmodx>
#include <amxmisc>
#include <cstrike>
#include <zp50_core>
#include <zp50_gamemodes>
#include <zp50_class_human>
#include <zp50_class_nemesis>
#include <zp50_class_zombie>
#include <zp50_ammopacks>

native tig_zombie_stage_get(id)
native tig_nemesis_ap(id)
native tig_level_get(id)
native tig_skills_get(id)

const LONG_GUNS = (1<<CSW_SCOUT)|(1<<CSW_XM1014)|(1<<CSW_MAC10)|(1<<CSW_AUG)|(1<<CSW_UMP45)|(1<<CSW_SG550)|(1<<CSW_GALIL)|(1<<CSW_FAMAS)|(1<<CSW_AWP)|(1<<CSW_MP5NAVY)|(1<<CSW_M249)|(1<<CSW_M3)|(1<<CSW_M4A1)|(1<<CSW_TMP)|(1<<CSW_G3SG1)|(1<<CSW_SG552)|(1<<CSW_AK47)|(1<<CSW_P90)

public plugin_init()
{
	register_plugin("TIG verification driver", "1.0", "TIG")
	register_srvcmd("tt_state", "cmd_state")
	register_srvcmd("tt_cmd", "cmd_cmd")
	register_srvcmd("tt_menu", "cmd_menu")
	register_srvcmd("tt_pick", "cmd_pick")
}

public cmd_state()
{
	new map[32], mode[32] = "none", players[32], num
	get_mapname(map, charsmax(map))
	if (zp_gamemodes_get_current() >= 0)
		zp_gamemodes_get_name(zp_gamemodes_get_current(), mode, charsmax(mode))
	get_players(players, num)
	server_print("map=%s mode=%s players=%d", map, mode, num)
	for (new i = 0; i < num; i++)
		print_player(players[i])
	return PLUGIN_HANDLED
}

print_player(id)
{
	new name[32], class[32] = "-", weapon[24] = "-", long_gun[24] = "-", clip, ammo, at[3]
	new bool:alive = bool:is_user_alive(id), bool:zombie = bool:zp_core_is_zombie(id), bool:nemesis = bool:zp_class_nemesis_get(id)
	get_user_name(id, name, charsmax(name))
	get_user_origin(id, at)
	if (nemesis)
		class = "Nemesis"
	else if (zombie)
		zp_class_zombie_get_name(zp_class_zombie_get_current(id), class, charsmax(class))
	else if (zp_class_human_get_current(id) >= 0)
		zp_class_human_get_name(zp_class_human_get_current(id), class, charsmax(class))
	if (alive && get_user_weapon(id, clip, ammo))
		get_weaponname(get_user_weapon(id, clip, ammo), weapon, charsmax(weapon))

	for (new i = 1; alive && i <= CSW_P90; i++)
		if (LONG_GUNS & (1 << i) && user_has_weapon(id, i))
			get_weaponname(i, long_gun, charsmax(long_gun))

	server_print("#%d %s | alive=%d zombie=%d class=%s stage=%d hp=%d ap=%d sp=%d level=%d skills=%d weapon=%s long=%s at=%d,%d,%d admin=%d", id, name, alive, zombie, class,
		alive && zombie ? tig_zombie_stage_get(id) : 0, get_user_health(id), nemesis ? tig_nemesis_ap(id) : get_user_armor(id),
		zp_ammopacks_get(id), tig_level_get(id), tig_skills_get(id), weapon, long_gun, at[0], at[1], at[2], is_user_admin(id))
}

// tt_cmd <id> <command> [argument]
public cmd_cmd()
{
	new id = read_player()
	if (!id)
		return PLUGIN_HANDLED

	new command[32], arg[64]
	read_argv(2, command, charsmax(command))
	read_argv(3, arg, charsmax(arg))
	if (arg[0])
		amxclient_cmd(id, command, arg)
	else
		amxclient_cmd(id, command)
	server_print("sent #%d: %s %s", id, command, arg)
	print_menu(id)
	print_player(id)
	return PLUGIN_HANDLED
}

public cmd_menu()
{
	new id = read_player()
	if (id)
		print_menu(id)
	return PLUGIN_HANDLED
}

// tt_pick <id> <plugin> <handler> <number>. A bot has no connection to send a menu key over, so this
// calls the menu's own handler the way AMXX does after the key press. For a menu with several pages,
// number is the item number tt_menu prints, not the key.
public cmd_pick()
{
	new id = read_player()
	if (!id)
		return PLUGIN_HANDLED

	new plugin[64], handler[32], number[8], old, menu, page
	read_argv(2, plugin, charsmax(plugin))
	read_argv(3, handler, charsmax(handler))
	read_argv(4, number, charsmax(number))
	add(plugin, charsmax(plugin), ".amxx")
	if (!player_menu_info(id, old, menu, page))
	{
		server_print("REFUSED: player #%d has no menu open", id)
		return PLUGIN_HANDLED
	}
	new pick = str_to_num(number) - 1
	if (menu >= 0 && !(0 <= pick < menu_items(menu)))
	{
		server_print("REFUSED: the menu has %d items", menu_items(menu))
		return PLUGIN_HANDLED
	}
	if (callfunc_begin(handler, plugin) != 1)
	{
		server_print("REFUSED: no handler %s in %s", handler, plugin)
		return PLUGIN_HANDLED
	}
	callfunc_push_int(id)
	if (menu >= 0)
		callfunc_push_int(menu)
	callfunc_push_int(pick)
	callfunc_end()
	server_print("picked #%d: %s in %s %s", id, number, plugin, handler)
	print_menu(id)
	print_player(id)
	return PLUGIN_HANDLED
}

print_menu(id)
{
	new old, menu, page, text[128], info[8], access, callback
	if (!player_menu_info(id, old, menu, page))
	{
		server_print("menu: none")
		return
	}
	if (menu < 0)
	{
		server_print("menu: open, text not readable (id %d)", old)
		return
	}
	server_print("menu: page %d of %d, 7 items a page", page + 1, menu_pages(menu))
	for (new i = 0; i < menu_items(menu); i++)
	{
		menu_item_getinfo(menu, i, access, info, charsmax(info), text, charsmax(text), callback)
		server_print("  item %d: %s", i + 1, text)
	}
}

read_player()
{
	new arg[8]
	read_argv(1, arg, charsmax(arg))
	new id = str_to_num(arg)
	if (1 <= id <= MaxClients && is_user_connected(id))
		return id
	server_print("no player #%s", arg)
	return 0
}

// Timeline in the server log
public zp_fw_gamemodes_start(mode)
{
	new name[32]
	zp_gamemodes_get_name(mode, name, charsmax(name))
	server_print("TT %.1f mode start: %s", get_gametime(), name)
}
public zp_fw_gamemodes_end(mode) server_print("TT %.1f mode end", get_gametime())
public zp_fw_core_infect_post(id, attacker) server_print("TT %.1f #%d became zombie, by #%d", get_gametime(), id, attacker)
public tig_fw_zombie_stage(id, stage) server_print("TT %.1f #%d stage %d", get_gametime(), id, stage)
