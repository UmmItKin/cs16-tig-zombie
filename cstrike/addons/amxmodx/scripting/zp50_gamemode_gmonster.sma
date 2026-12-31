/*================================================================================

	--------------------------------
	-*- [ZP] Game Mode: G-Monster -*-
	--------------------------------

	RE2 line: one random human becomes the G-Virus Monster, everybody else stays
	human. Stage rules are in zp50_zombie_stages.

	ZP pauses this plugin outside its own rounds, so everything is set up in
	plugin_precache, like the stock modes.

================================================================================*/

#include <amxmodx>
#include <cs_teams_api>
#include <zp50_core>
#include <zp50_gamemodes>
#include <zp50_deathmatch>

native tig_gmonster_make(id, players) // zp50_gvirus_monster

new g_hud_sync, g_target
new cvar_gmonster_chance, cvar_gmonster_min_players

public plugin_precache()
{
	register_plugin("[ZP] Game Mode: G-Monster", "1.0", "TIG")
	zp_gamemodes_register("G-Monster")

	g_hud_sync = CreateHudSyncObj()
	cvar_gmonster_chance = register_cvar("zp_gmonster_chance", "20") // guess: 1 in X
	cvar_gmonster_min_players = register_cvar("zp_gmonster_min_players", "0")
}

// No respawning, and nobody comes back as a zombie
public zp_fw_deathmatch_respawn_pre(id)
{
	return PLUGIN_HANDLED
}

public zp_fw_core_spawn_post(id)
{
	zp_core_respawn_as_zombie(id, false)
}

public zp_fw_gamemodes_choose_pre(game_mode_id, skipchecks)
{
	if (skipchecks)
		return PLUGIN_CONTINUE

	if (random_num(1, get_pcvar_num(cvar_gmonster_chance)) != 1)
		return PLUGIN_HANDLED

	if (zp_core_get_human_count() < get_pcvar_num(cvar_gmonster_min_players))
		return PLUGIN_HANDLED

	return PLUGIN_CONTINUE
}

// An admin may pick the player
public zp_fw_gamemodes_choose_post(game_mode_id, target_player) g_target = target_player

public zp_fw_gamemodes_start(game_mode_id)
{
	new players[32], num
	get_players(players, num, "a")

	if (!num)
		return

	new monster = is_user_alive(g_target) ? g_target : players[random(num)]

	tig_gmonster_make(monster, num)

	for (new i = 0; i < num; i++)
	{
		if (players[i] != monster)
			cs_set_player_team(players[i], CS_TEAM_CT)
	}

	set_hudmessage(255, 0, 255, -1.0, 0.18, 1, 0.0, 5.0, 1.0, 1.0, -1)
	ShowSyncHudMsg(0, g_hud_sync, "G-virus Monster Detected")
}
