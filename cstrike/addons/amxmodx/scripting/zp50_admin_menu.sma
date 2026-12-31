/*================================================================================
	
	-----------------------
	-*- [ZP] Admin Menu -*-
	-----------------------
	
	This plugin is part of Zombie Plague Mod and is distributed under the
	terms of the GNU General Public License. Check ZP_ReadMe.txt for details.
	
	TIG: G-Monster instead of Survivor, SP, and the stock AMXX menus for maps
	(configs/maps.ini), kick and ban.
	
================================================================================*/

#include <amxmodx>
#include <amxmisc>
#include <cstrike>
#include <fakemeta>
#include <hamsandwich>
#include <amx_settings_api>
#include <zp50_core>
#include <zp50_gamemodes>
#define LIBRARY_NEMESIS "zp50_class_nemesis"
#include <zp50_class_nemesis>
#include <zp50_admin_commands>
#include <zp50_ammopacks>
#include <zp50_colorchat>

native tig_gmonster_make(id, players) // zp50_gvirus_monster

#define SP_GIFT 100 // guess

// Settings file
new const ZP_SETTINGS_FILE[] = "zombieplague.ini"

#define ACCESSFLAG_MAX_LENGTH 2

// Access flags
new g_access_make_zombie[ACCESSFLAG_MAX_LENGTH] = "d"
new g_access_make_human[ACCESSFLAG_MAX_LENGTH] = "d"
new g_access_make_nemesis[ACCESSFLAG_MAX_LENGTH] = "d"
new g_access_respawn_players[ACCESSFLAG_MAX_LENGTH] = "d"
new g_access_start_game_mode[ACCESSFLAG_MAX_LENGTH] = "d"

// Admin menu actions
enum
{
	ACTION_INFECT_CURE = 0,
	ACTION_MAKE_NEMESIS,
	ACTION_MAKE_GMONSTER,
	ACTION_RESPAWN_PLAYER,
	ACTION_START_GAME_MODE,
	ACTION_CHANGE_MAP,
	ACTION_VOTE_MAP,
	ACTION_GIVE_SP,
	ACTION_AMXX_MENU
}

// Menu keys
const KEYSMENU = MENU_KEY_1|MENU_KEY_2|MENU_KEY_3|MENU_KEY_4|MENU_KEY_5|MENU_KEY_6|MENU_KEY_7|MENU_KEY_8|MENU_KEY_9|MENU_KEY_0

// CS Player PData Offsets (win32)
const OFFSET_CSMENUCODE = 205

#define MAXPLAYERS 32

// For player/mode list menu handlers
#define PL_ACTION g_menu_data[id][0]
#define MENU_PAGE_PLAYERS g_menu_data[id][1]
#define MENU_PAGE_GAME_MODES g_menu_data[id][2]
new g_menu_data[MAXPLAYERS+1][3]

new g_MaxPlayers

public plugin_init()
{
	register_plugin("[ZP] Admin Menus", ZP_VERSION_STRING, "ZP Dev Team")
	
	g_MaxPlayers = get_maxplayers()
	
	register_menu("Admin Menu", KEYSMENU, "menu_admin")
	register_clcmd("say /adminmenu", "clcmd_adminmenu")
	register_clcmd("say adminmenu", "clcmd_adminmenu")
}

public plugin_precache()
{
	// Load from external file, save if not found
	if (!amx_load_setting_string(ZP_SETTINGS_FILE, "Access Flags", "MAKE ZOMBIE", g_access_make_zombie, charsmax(g_access_make_zombie)))
		amx_save_setting_string(ZP_SETTINGS_FILE, "Access Flags", "MAKE ZOMBIE", g_access_make_zombie)
	if (!amx_load_setting_string(ZP_SETTINGS_FILE, "Access Flags", "MAKE HUMAN", g_access_make_human, charsmax(g_access_make_human)))
		amx_save_setting_string(ZP_SETTINGS_FILE, "Access Flags", "MAKE ZOMBIE", g_access_make_human)
	if (!amx_load_setting_string(ZP_SETTINGS_FILE, "Access Flags", "MAKE NEMESIS", g_access_make_nemesis, charsmax(g_access_make_nemesis)))
		amx_save_setting_string(ZP_SETTINGS_FILE, "Access Flags", "MAKE NEMESIS", g_access_make_nemesis)
	if (!amx_load_setting_string(ZP_SETTINGS_FILE, "Access Flags", "RESPAWN PLAYERS", g_access_respawn_players, charsmax(g_access_respawn_players)))
		amx_save_setting_string(ZP_SETTINGS_FILE, "Access Flags", "RESPAWN PLAYERS", g_access_respawn_players)
	if (!amx_load_setting_string(ZP_SETTINGS_FILE, "Access Flags", "START GAME MODE", g_access_start_game_mode, charsmax(g_access_start_game_mode)))
		amx_save_setting_string(ZP_SETTINGS_FILE, "Access Flags", "START GAME MODE", g_access_start_game_mode)
}

public plugin_natives()
{
	register_library("zp50_admin_menu")
	register_native("zp_admin_menu_show", "native_admin_menu_show")
	
	set_module_filter("module_filter")
	set_native_filter("native_filter")
}
public module_filter(const module[])
{
	if (equal(module, LIBRARY_NEMESIS))
		return PLUGIN_HANDLED;
	
	return PLUGIN_CONTINUE;
}
public native_filter(const name[], index, trap)
{
	if (!trap)
		return PLUGIN_HANDLED;
		
	return PLUGIN_CONTINUE;
}

public native_admin_menu_show(plugin_id, num_params)
{
	new id = get_param(1)
	
	if (!is_user_connected(id))
	{
		log_error(AMX_ERR_NATIVE, "[ZP] Invalid Player (%d)", id)
		return false;
	}
	
	show_menu_admin(id)
	return true;
}

public client_disconnect(id)
{
	// Reset remembered menu pages
	MENU_PAGE_GAME_MODES = 0
	MENU_PAGE_PLAYERS = 0
}

public clcmd_adminmenu(id)
{
	show_menu_admin(id)
}

add_item(menu[], size, number, const text[], bool:available)
{
	new len = strlen(menu)
	formatex(menu[len], size - len, available ? "\r%d.\w %s^n" : "\d%d. %s^n", number, text)
}

// Admin Menu
show_menu_admin(id)
{
	new menu[512] = "\yTiG 管理員選單^n^n", userflags = get_user_flags(id)
	
	add_item(menu, charsmax(menu), 1, "感染 / 變回人類", !!(userflags & (read_flags(g_access_make_zombie) | read_flags(g_access_make_human))))
	add_item(menu, charsmax(menu), 2, "變成 N 王", !!(userflags & read_flags(g_access_make_nemesis)))
	add_item(menu, charsmax(menu), 3, "變成 G 王", !!(userflags & read_flags(g_access_make_nemesis)))
	add_item(menu, charsmax(menu), 4, "復活玩家", !!(userflags & read_flags(g_access_respawn_players)))
	add_item(menu, charsmax(menu), 5, "開始遊戲模式", !!(userflags & read_flags(g_access_start_game_mode)))
	add_item(menu, charsmax(menu), 6, "更換地圖", !!(userflags & ADMIN_MAP))
	add_item(menu, charsmax(menu), 7, "投票換圖", !!(userflags & ADMIN_VOTE))
	add_item(menu, charsmax(menu), 8, "給予 100 SP", !!(userflags & read_flags(g_access_respawn_players)))
	add_item(menu, charsmax(menu), 9, "踢出 / 封鎖 / 伺服器設定", !!(userflags & ADMIN_MENU))
	add(menu, charsmax(menu), "^n\r0.\w 離開")
	
	// Fix for AMXX custom menus
	set_pdata_int(id, OFFSET_CSMENUCODE, 0)
	show_menu(id, KEYSMENU, menu, -1, "Admin Menu")
}

// Player List Menu
show_menu_player_list(id)
{
	static menu[128], player_name[32]
	new menuid, player, buffer[2], userflags = get_user_flags(id)
	
	// Title
	switch (PL_ACTION)
	{
		case ACTION_INFECT_CURE: formatex(menu, charsmax(menu), "%L\r", id, "MENU_ADMIN1")
		case ACTION_MAKE_NEMESIS: formatex(menu, charsmax(menu), "%L\r", id, "MENU_ADMIN2")
		case ACTION_MAKE_GMONSTER: copy(menu, charsmax(menu), "變成 G 王\r")
		case ACTION_GIVE_SP: formatex(menu, charsmax(menu), "給予 %d SP\r", SP_GIFT)
		case ACTION_RESPAWN_PLAYER: formatex(menu, charsmax(menu), "%L\r", id, "MENU_ADMIN4")
	}
	menuid = menu_create(menu, "menu_player_list")
	
	// Player List
	for (player = 0; player <= g_MaxPlayers; player++)
	{
		// Skip if not connected
		if (!is_user_connected(player))
			continue;
		
		// Get player's name
		get_user_name(player, player_name, charsmax(player_name))
		
		// Format text depending on the action to take
		switch (PL_ACTION)
		{
			case ACTION_INFECT_CURE: // Infect/Cure command
			{
				if (zp_core_is_zombie(player))
				{
					if ((userflags & read_flags(g_access_make_human)) && is_user_alive(player))
						formatex(menu, charsmax(menu), "%s \r[%L]", player_name, id, (LibraryExists(LIBRARY_NEMESIS, LibType_Library) && zp_class_nemesis_get(player)) ? "CLASS_NEMESIS" : "CLASS_ZOMBIE")
					else
						formatex(menu, charsmax(menu), "\d%s [%L]", player_name, id, (LibraryExists(LIBRARY_NEMESIS, LibType_Library) && zp_class_nemesis_get(player)) ? "CLASS_NEMESIS" : "CLASS_ZOMBIE")
				}
				else
				{
					if ((userflags & read_flags(g_access_make_zombie)) && is_user_alive(player))
						formatex(menu, charsmax(menu), "%s \y[%L]", player_name, id, "CLASS_HUMAN")
					else
						formatex(menu, charsmax(menu), "\d%s [%L]", player_name, id, "CLASS_HUMAN")
				}
			}
			case ACTION_MAKE_NEMESIS: // Nemesis command
			{
				if (LibraryExists(LIBRARY_NEMESIS, LibType_Library) && (userflags & read_flags(g_access_make_nemesis)) && is_user_alive(player) && !zp_class_nemesis_get(player))
				{
					if (zp_core_is_zombie(player))
						formatex(menu, charsmax(menu), "%s \r[%L]", player_name, id, (LibraryExists(LIBRARY_NEMESIS, LibType_Library) && zp_class_nemesis_get(player)) ? "CLASS_NEMESIS" : "CLASS_ZOMBIE")
					else
						formatex(menu, charsmax(menu), "%s \y[%L]", player_name, id, "CLASS_HUMAN")
				}
				else
					formatex(menu, charsmax(menu), "\d%s [%L]", player_name, id, zp_core_is_zombie(player) ? (LibraryExists(LIBRARY_NEMESIS, LibType_Library) && zp_class_nemesis_get(player)) ? "CLASS_NEMESIS" : "CLASS_ZOMBIE" : "CLASS_HUMAN")
			}
			case ACTION_MAKE_GMONSTER:
				formatex(menu, charsmax(menu), can_be_gmonster(player) ? "%s" : "\d%s", player_name)
			case ACTION_GIVE_SP:
				formatex(menu, charsmax(menu), "%s \y[%d SP]", player_name, zp_ammopacks_get(player))
			case ACTION_RESPAWN_PLAYER: // Respawn command
			{
				if ((userflags & read_flags(g_access_respawn_players)) && allowed_respawn(player))
					formatex(menu, charsmax(menu), "%s", player_name)
				else
					formatex(menu, charsmax(menu), "\d%s", player_name)
			}
		}
		
		// Add player
		buffer[0] = player
		buffer[1] = 0
		menu_additem(menuid, menu, buffer)
	}
	
	// Back - Next - Exit
	formatex(menu, charsmax(menu), "%L", id, "MENU_BACK")
	menu_setprop(menuid, MPROP_BACKNAME, menu)
	formatex(menu, charsmax(menu), "%L", id, "MENU_NEXT")
	menu_setprop(menuid, MPROP_NEXTNAME, menu)
	formatex(menu, charsmax(menu), "%L", id, "MENU_EXIT")
	menu_setprop(menuid, MPROP_EXITNAME, menu)
	
	// If remembered page is greater than number of pages, clamp down the value
	MENU_PAGE_PLAYERS = min(MENU_PAGE_PLAYERS, menu_pages(menuid)-1)
	
	// Fix for AMXX custom menus
	set_pdata_int(id, OFFSET_CSMENUCODE, 0)
	menu_display(id, menuid, MENU_PAGE_PLAYERS)
}

// Game Mode List Menu
show_menu_game_mode_list(id)
{
	static menu[128], transkey[64]
	new menuid, index, itemdata[2], game_mode_count = zp_gamemodes_get_count()
	
	// Title
	formatex(menu, charsmax(menu), "%L:\r", id, "MENU_INFO4")
	menuid = menu_create(menu, "menu_game_mode_list")
	
	// Item List
	for (index = 0; index < game_mode_count; index++)
	{
		// Add Game Mode Name
		zp_gamemodes_get_name(index, menu, charsmax(menu))
		
		// ML support for mode name
		formatex(transkey, charsmax(transkey), "MODENAME %s", menu)
		if (GetLangTransKey(transkey) != TransKey_Bad) formatex(menu, charsmax(menu), "%L", id, transkey)
		
		itemdata[0] = index
		itemdata[1] = 0
		menu_additem(menuid, menu, itemdata)
	}
	
	// No game modes to display?
	if (menu_items(menuid) <= 0)
	{
		menu_destroy(menuid)
		return;
	}
	
	// Back - Next - Exit
	formatex(menu, charsmax(menu), "%L", id, "MENU_BACK")
	menu_setprop(menuid, MPROP_BACKNAME, menu)
	formatex(menu, charsmax(menu), "%L", id, "MENU_NEXT")
	menu_setprop(menuid, MPROP_NEXTNAME, menu)
	formatex(menu, charsmax(menu), "%L", id, "MENU_EXIT")
	menu_setprop(menuid, MPROP_EXITNAME, menu)
	
	// If remembered page is greater than number of pages, clamp down the value
	MENU_PAGE_GAME_MODES = min(MENU_PAGE_GAME_MODES, menu_pages(menuid)-1)
	
	// Fix for AMXX custom menus
	set_pdata_int(id, OFFSET_CSMENUCODE, 0)
	menu_display(id, menuid, MENU_PAGE_GAME_MODES)
}

// Admin Menu
public menu_admin(id, key)
{
	// Player disconnected?
	if (!is_user_connected(id))
		return PLUGIN_HANDLED;
	
	new userflags = get_user_flags(id)
	
	switch (key)
	{
		case ACTION_INFECT_CURE: // Infect/Cure command
		{
			if (userflags & (read_flags(g_access_make_zombie) | read_flags(g_access_make_human)))
			{
				// Show player list for admin to pick a target
				PL_ACTION = ACTION_INFECT_CURE
				show_menu_player_list(id)
			}
			else
			{
				zp_colored_print(id, "%L", id, "CMD_NOT_ACCESS")
				show_menu_admin(id)
			}
		}
		case ACTION_MAKE_NEMESIS: // Nemesis command
		{
			if (LibraryExists(LIBRARY_NEMESIS, LibType_Library) && (userflags & read_flags(g_access_make_nemesis)))
			{
				// Show player list for admin to pick a target
				PL_ACTION = ACTION_MAKE_NEMESIS
				show_menu_player_list(id)
			}
			else
			{
				zp_colored_print(id, "%L", id, "CMD_NOT_ACCESS")
				show_menu_admin(id)
			}
		}
		case ACTION_MAKE_GMONSTER, ACTION_GIVE_SP:
		{
			if (userflags & (key == ACTION_GIVE_SP ? read_flags(g_access_respawn_players) : read_flags(g_access_make_nemesis)))
			{
				PL_ACTION = key
				show_menu_player_list(id)
			}
			else
			{
				zp_colored_print(id, "%L", id, "CMD_NOT_ACCESS")
				show_menu_admin(id)
			}
		}
		// Stock AMXX menus, they check the access themselves
		case ACTION_CHANGE_MAP: client_cmd(id, "amx_mapmenu")
		case ACTION_VOTE_MAP: client_cmd(id, "amx_votemapmenu")
		case ACTION_AMXX_MENU: client_cmd(id, "amxmodmenu")
		case ACTION_RESPAWN_PLAYER: // Respawn command
		{
			if (userflags & read_flags(g_access_respawn_players))
			{
				// Show player list for admin to pick a target
				PL_ACTION = ACTION_RESPAWN_PLAYER
				show_menu_player_list(id)
			}
			else
			{
				zp_colored_print(id, "%L", id, "CMD_NOT_ACCESS")
				show_menu_admin(id)
			}
		}
		case ACTION_START_GAME_MODE: // Start Game Mode command
		{
			if (userflags & read_flags(g_access_start_game_mode))
				show_menu_game_mode_list(id)
			else
			{
				zp_colored_print(id, "%L", id, "CMD_NOT_ACCESS")
				show_menu_admin(id)
			}
		}
	}
	
	return PLUGIN_HANDLED;
}

// Player List Menu
public menu_player_list(id, menuid, item)
{
	// Menu was closed
	if (item == MENU_EXIT)
	{
		MENU_PAGE_PLAYERS = 0
		menu_destroy(menuid)
		show_menu_admin(id)
		return PLUGIN_HANDLED;
	}
	
	// Remember player's menu page
	MENU_PAGE_PLAYERS = item / 7
	
	// Retrieve player id
	new buffer[2], dummy, player
	menu_item_getinfo(menuid, item, dummy, buffer, charsmax(buffer), _, _, dummy)
	player = buffer[0]
	
	// Perform action on player
	
	// Get admin flags
	new userflags = get_user_flags(id)
	
	// Make sure it's still connected
	if (is_user_connected(player))
	{
		// Perform the right action if allowed
		switch (PL_ACTION)
		{
			case ACTION_INFECT_CURE: // Infect/Cure command
			{
				if (zp_core_is_zombie(player))
				{
					if ((userflags & read_flags(g_access_make_human)) && is_user_alive(player))
						zp_admin_commands_human(id, player)
					else
						zp_colored_print(id, "%L", id, "CMD_NOT")
				}
				else
				{
					if ((userflags & read_flags(g_access_make_zombie)) && is_user_alive(player))
						zp_admin_commands_zombie(id, player)
					else
						zp_colored_print(id, "%L", id, "CMD_NOT")
				}
			}
			case ACTION_MAKE_NEMESIS: // Nemesis command
			{
				if (LibraryExists(LIBRARY_NEMESIS, LibType_Library) && (userflags & read_flags(g_access_make_nemesis)) && is_user_alive(player) && !zp_class_nemesis_get(player))
					zp_admin_commands_nemesis(id, player)
				else
					zp_colored_print(id, "%L", id, "CMD_NOT")
			}
			case ACTION_MAKE_GMONSTER:
			{
				if ((userflags & read_flags(g_access_make_nemesis)) && can_be_gmonster(player))
					make_gmonster(id, player)
				else
					zp_colored_print(id, "%L", id, "CMD_NOT")
			}
			case ACTION_GIVE_SP:
			{
				if (userflags & read_flags(g_access_respawn_players))
				{
					zp_ammopacks_set(player, zp_ammopacks_get(player) + SP_GIFT)
					announce(id, player, "獲得 100 SP")
				}
				else
					zp_colored_print(id, "%L", id, "CMD_NOT")
			}
			case ACTION_RESPAWN_PLAYER: // Respawn command
			{
				if ((userflags & read_flags(g_access_respawn_players)) && allowed_respawn(player))
					zp_admin_commands_respawn(id, player)
				else
					zp_colored_print(id, "%L", id, "CMD_NOT")
			}
		}
	}
	else
		zp_colored_print(id, "%L", id, "CMD_NOT")
	
	menu_destroy(menuid)
	show_menu_player_list(id)
	return PLUGIN_HANDLED;
}

// Game Mode List Menu
public menu_game_mode_list(id, menuid, item)
{
	// Menu was closed
	if (item == MENU_EXIT)
	{
		MENU_PAGE_GAME_MODES = 0
		menu_destroy(menuid)
		show_menu_admin(id)
		return PLUGIN_HANDLED;
	}
	
	// Remember game modes menu page
	MENU_PAGE_GAME_MODES = item / 7
	
	// Retrieve game mode id
	new itemdata[2], dummy, game_mode_id
	menu_item_getinfo(menuid, item, dummy, itemdata, charsmax(itemdata), _, _, dummy)
	game_mode_id = itemdata[0]
	
	// Attempt to start game mode
	zp_admin_commands_start_mode(id, game_mode_id)
	
	menu_destroy(menuid)
	show_menu_game_mode_list(id)
	return PLUGIN_HANDLED;
}

bool:can_be_gmonster(id) return is_user_alive(id) && !zp_core_is_zombie(id) && !zp_core_is_last_human(id)

make_gmonster(id, player)
{
	if (zp_gamemodes_get_current() != ZP_NO_GAME_MODE)
	{
		new players[32], num
		get_players(players, num, "a")
		tig_gmonster_make(player, num)
	}
	else if (!zp_gamemodes_start(zp_gamemodes_get_id("G-Monster"), player))
	{
		zp_colored_print(id, "%L", id, "GAME_MODE_CANT_START")
		return
	}
	
	announce(id, player, "變成 G 王")
}

announce(id, player, const what[])
{
	new admin_name[32], player_name[32]
	get_user_name(id, admin_name, charsmax(admin_name))
	get_user_name(player, player_name, charsmax(player_name))
	zp_colored_print(0, "ADMIN %s - %s %s", admin_name, player_name, what)
	log_amx("Cmd: ^"%s^" - ^"%s^" %s", admin_name, player_name, what)
}

// Checks if a player is allowed to respawn
allowed_respawn(id)
{
	if (is_user_alive(id))
		return false;
	
	new CsTeams:team = cs_get_user_team(id)
	
	if (team == CS_TEAM_SPECTATOR || team == CS_TEAM_UNASSIGNED)
		return false;
	
	return true;
}
