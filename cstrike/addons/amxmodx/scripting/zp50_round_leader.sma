/*================================================================================

	--------------------------------
	-*- [ZP] Random Human Classes -*-
	--------------------------------

	Until the zombies appear everybody is a Classic Human with only a pistol: long
	guns of the last round are gone, those on the floor cannot be taken, and bots do
	not fight. Then every human left is drawn: one each as Leon, Claire, Ada
	(README.md) and the trailer's Immune Leader, the others half of each normal class,
	and the primary weapon menu opens for the Classic Humans. Whoever becomes human later gets a random
	normal class. There is no class menu.

	This must not register a game mode: ZP pauses game mode plugins outside
	their own rounds.

================================================================================*/

#include <amxmodx>
#include <cstrike>
#include <fakemeta_util>
#include <hamsandwich>
#include <zp50_core>
#include <zp50_gamemodes>
#include <zp50_class_human>

#define LONG_GUNS (CSW_ALL_SHOTGUNS | CSW_ALL_SMGS | CSW_ALL_RIFLES | CSW_ALL_SNIPERRIFLES | CSW_ALL_MACHINEGUNS)

new g_leader_classes[4]
new g_normal_classes[2]
new bool:g_drawing
new cvar_primary, cvar_secondary

public plugin_init()
{
	register_plugin("[ZP] Round Leader Draw", "1.1", "TIG")
	RegisterHam(Ham_Touch, "armoury_entity", "fw_TouchArmoury")
}

// Classes are registered in plugin_precache of the class plugins, so look them up here
public plugin_cfg()
{
	cvar_primary = get_cvar_pointer("zp_buy_custom_primary")
	cvar_secondary = get_cvar_pointer("zp_buy_custom_secondary")

	g_leader_classes[0] = zp_class_human_get_id("RPD Leon Kennedy")
	g_leader_classes[1] = zp_class_human_get_id("Claire Redfield")
	g_leader_classes[2] = zp_class_human_get_id("Ada Wong")
	g_leader_classes[3] = zp_class_human_get_id("免疫者 Leader")
	g_normal_classes[0] = zp_class_human_get_id("Classic Human")
	g_normal_classes[1] = zp_class_human_get_id("特種部隊 Supporter")
}

// Every spawn and antidote. ZP applies the next class right after this forward.
public zp_fw_core_cure(id, attacker)
{
	if (g_drawing)
		return

	new bool:waiting = zp_gamemodes_get_current() == ZP_NO_GAME_MODE
	zp_class_human_set_next(id, g_normal_classes[waiting ? 0 : random(sizeof g_normal_classes)])
	if (waiting)
	{
		strip_long_guns(id)
		set_cvar_num("yb_ignore_enemies", 1)
	}
}

strip_long_guns(id)
{
	new weapons[32], num
	get_user_weapons(id, weapons, num)
	for (new i = 0; i < num; i++)
	{
		if (LONG_GUNS & (1 << weapons[i]))
			fm_strip_user_gun(id, weapons[i])
	}
}

// Some maps have guns on the floor
public fw_TouchArmoury(ent, id)
{
	return zp_gamemodes_get_current() == ZP_NO_GAME_MODE && LONG_GUNS & (1 << cs_get_armoury_type(ent)) ? HAM_SUPERCEDE : HAM_IGNORED
}

public zp_fw_gamemodes_end(game_mode_id) set_pcvar_num(cvar_primary, 0)

// Must load after the game modes: their zombies exist now
public zp_fw_gamemodes_start(game_mode_id)
{
	set_cvar_num("yb_ignore_enemies", 0)

	// ZP opens its weapon menus 0.1 s after each cure. Leave the pistol alone this time.
	set_pcvar_num(cvar_primary, 1)
	set_pcvar_num(cvar_secondary, 0)
	set_task(0.3, "pistols_on")

	new players[32], num, humans
	get_players(players, num, "a")
	for (new i = 0; i < num; i++)
	{
		if (!zp_core_is_zombie(players[i]))
			players[humans++] = players[i]
	}

	// Curing a human re-applies the class without a respawn
	g_drawing = true
	for (new i = 0; humans > 0; i++)
	{
		new pick = random(humans), id = players[pick]
		players[pick] = players[--humans]
		zp_class_human_set_next(id, i < sizeof g_leader_classes ? g_leader_classes[i] : g_normal_classes[i % sizeof g_normal_classes])
		zp_core_force_cure(id)
	}
	g_drawing = false
}

public pistols_on() set_pcvar_num(cvar_secondary, 1)
