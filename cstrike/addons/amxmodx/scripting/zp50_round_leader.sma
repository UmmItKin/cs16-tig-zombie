/*================================================================================

	-----------------------------
	-*- [ZP] Round Leader Draw -*-
	-----------------------------

	Every round, whatever the mode, random humans are drawn as Leon, Claire and
	Ada (README.md), and one as the trailer's Immune Leader. They keep the class until they are infected or respawn.

	This must not register a game mode: ZP pauses game mode plugins outside
	their own rounds.

================================================================================*/

#include <amxmodx>
#include <zp50_core>
#include <zp50_gamemodes>
#include <zp50_class_human>

new g_leader_classes[4]
new bool:g_drawn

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

// Curing a human re-applies the class without a respawn. The player's own choice is restored for next round.
make_leader(id, classid)
{
	new own = zp_class_human_get_next(id)

	zp_class_human_set_next(id, classid)
	zp_core_force_cure(id)
	zp_class_human_set_next(id, own == ZP_INVALID_HUMAN_CLASS ? 0 : own)
}
