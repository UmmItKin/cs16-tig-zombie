/*================================================================================

	--------------------------------
	-*- [ZP] Random Human Classes -*-
	--------------------------------

	Every round, whatever the mode, random humans are drawn as Leon, Claire and
	Ada (README.md), and one as the trailer's Immune Leader. They keep the class
	until they are infected or respawn. Everybody else gets a random normal class
	on every spawn. There is no class menu.

	This must not register a game mode: ZP pauses game mode plugins outside
	their own rounds.

================================================================================*/

#include <amxmodx>
#include <zp50_core>
#include <zp50_gamemodes>
#include <zp50_class_human>

new g_leader_classes[4]
new g_normal_classes[2]
new bool:g_drawn, bool:g_making_leader

public plugin_init()
{
	register_plugin("[ZP] Round Leader Draw", "1.1", "TIG")
}

// Classes are registered in plugin_precache of the class plugins, so look them up here
public plugin_cfg()
{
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
	if (!g_making_leader)
		zp_class_human_set_next(id, g_normal_classes[random(sizeof g_normal_classes)])
}

public zp_fw_gamemodes_end(game_mode_id)
{
	g_drawn = false
}

// ZP chooses again when somebody dies or leaves during the countdown, so draw only once
public zp_fw_gamemodes_choose_post(game_mode_id, target_player)
{
	if (g_drawn)
		return

	new players[32], num
	get_players(players, num, "a")

	for (new i = 0; i < sizeof g_leader_classes && num > 0; i++)
	{
		new pick = random(num)
		make_leader(players[pick], g_leader_classes[i])
		players[pick] = players[--num]
		g_drawn = true
	}
}

// Curing a human re-applies the class without a respawn
make_leader(id, classid)
{
	g_making_leader = true
	zp_class_human_set_next(id, classid)
	zp_core_force_cure(id)
	g_making_leader = false
}
