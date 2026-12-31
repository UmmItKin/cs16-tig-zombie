/*================================================================================

	-------------------------
	-*- [ZP] Game Mode: NG -*-
	-------------------------

	TiG notes: two random players become the Nemesis and the G-Virus Monster,
	everybody else stays human. Leaders are not picked. Stage rules are in
	zp50_zombie_stages.

	ZP pauses this plugin outside its own rounds, so everything is set up in
	plugin_precache, like the stock modes.

================================================================================*/

#include <amxmodx>
#include <fun>
#include <cs_teams_api>
#include <zp50_core>
#include <zp50_gamemodes>
#include <zp50_class_nemesis>
#include <zp50_class_zombie>
#include <zp50_deathmatch>

native tig_is_leader(id) // zp50_leader_weapons

#define GMONSTER_HP_PER_PLAYER 650 // same as zp50_gamemode_gmonster
#define MIN_PLAYERS 3              // two bosses and somebody to fight

new g_hud_sync, cvar_ng_chance

public plugin_precache()
{
	register_plugin("[ZP] Game Mode: NG", "1.0", "TIG")
	zp_gamemodes_register("NG Mode")

	g_hud_sync = CreateHudSyncObj()
	cvar_ng_chance = register_cvar("zp_ng_chance", "4") // guess: 1 in X
}

// No respawning, and nobody comes back as a zombie
public zp_fw_deathmatch_respawn_pre(id) return PLUGIN_HANDLED
public zp_fw_core_spawn_post(id) zp_core_respawn_as_zombie(id, false)

public zp_fw_gamemodes_choose_pre(game_mode_id, skipchecks)
{
	if (zp_core_get_human_count() < MIN_PLAYERS)
		return PLUGIN_HANDLED

	return skipchecks || random_num(1, get_pcvar_num(cvar_ng_chance)) == 1 ? PLUGIN_CONTINUE : PLUGIN_HANDLED
}

public zp_fw_gamemodes_start(game_mode_id)
{
	new players[32], num
	get_players(players, num, "a")
	new monster = take_player(players, num), nemesis = take_player(players, num)

	// The player's own zombie class choice is restored for later rounds
	new own = zp_class_zombie_get_next(monster)
	zp_class_zombie_set_next(monster, zp_class_zombie_get_id("G-Virus Monster"))
	zp_core_infect(monster, monster)
	zp_class_zombie_set_next(monster, own == ZP_INVALID_ZOMBIE_CLASS ? 0 : own)
	set_user_health(monster, max(get_user_health(monster), GMONSTER_HP_PER_PLAYER * (num + 2)))
	zp_class_nemesis_set(nemesis)

	for (new i = 0; i < num; i++)
		cs_set_player_team(players[i], CS_TEAM_CT)

	set_hudmessage(255, 0, 255, -1.0, 0.18, 1, 0.0, 5.0, 1.0, 1.0, -1)
	ShowSyncHudMsg(0, g_hud_sync, "NG Detected")
}

// Takes a random player out of the list. A leader only when nobody else is left.
take_player(players[], &num)
{
	new candidates[32], count
	for (new i = 0; i < num; i++)
	{
		if (!tig_is_leader(players[i]))
			candidates[count++] = i
	}

	new pick = count ? candidates[random(count)] : random(num), id = players[pick]
	players[pick] = players[--num]
	return id
}
