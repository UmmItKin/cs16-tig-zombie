/*================================================================================

	-------------------------------------------
	-*- [ZP] Class Banner (top center) -*-
	-------------------------------------------

	Shows the player's current class name in red at the top center of the
	screen, as in the reference trailer ("免疫者 Leader", "G-virus Monster").

================================================================================*/

#include <amxmodx>
#include <zp50_core>
#include <zp50_class_human>
#include <zp50_class_zombie>
#include <zp50_class_nemesis>
#include <zp50_class_survivor>

native tig_zombie_stage_get(id) // zp50_zombie_stages
native tig_nemesis_ap(id)       // zp50_nemesis_moves
native tig_nemesis_rockets(id)

new g_hud_banner

public plugin_init()
{
	register_plugin("[ZP] Class Banner", "1.0", "TIG")

	// Refresh once a second. ponytail: no fade-in, the HUD line is just redrawn.
	set_task(1.0, "show_banners", 0, "", 0, "b")

	g_hud_banner = CreateHudSyncObj()
}

public show_banners()
{
	new players[32], num
	get_players(players, num, "ac") // no bots

	for (new i = 0; i < num; i++)
		show_banner(players[i])
}

show_banner(id)
{
	new name[64], stage = tig_zombie_stage_get(id)

	if (zp_class_nemesis_get(id))
		formatex(name, charsmax(name), "Nemesis N-%d^nAP: %d/1000 | RPG: %d", stage, tig_nemesis_ap(id), tig_nemesis_rockets(id))
	else if (zp_class_survivor_get(id))
		copy(name, charsmax(name), "Survivor")
	else if (stage)
		formatex(name, charsmax(name), "G-virus Monster^nG-%d", stage)
	else if (zp_core_is_zombie(id))
		zp_class_zombie_get_name(zp_class_zombie_get_current(id), name, charsmax(name))
	else
		zp_class_human_get_name(zp_class_human_get_current(id), name, charsmax(name))

	set_hudmessage(255, 0, 0, -1.0, 0.05, 0, 0.0, 1.2, 0.0, 0.0)
	ShowSyncHudMsg(id, g_hud_banner, "%s", name)
}
