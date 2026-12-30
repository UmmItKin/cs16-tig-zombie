/*================================================================================

	--------------------------------
	-*- [ZP] Game Mode: G-Monster -*-
	--------------------------------

	RE2 line: one random human who is not a leader becomes the G-Virus Monster,
	everybody else stays human. Stage rules are in zp50_zombie_stages.

	ZP pauses this plugin outside its own rounds, so everything is set up in
	plugin_precache, like the stock modes.

================================================================================*/

#include <amxmodx>
#include <fun>
#include <cs_teams_api>
#include <zp50_core>
#include <zp50_gamemodes>
#include <zp50_class_human>
#include <zp50_class_zombie>
#include <zp50_deathmatch>

#define GMONSTER_HP_PER_PLAYER 1000 // guess: same as Nemesis

new g_hud_sync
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

public zp_fw_gamemodes_start(game_mode_id)
{
	new players[32], num
	get_players(players, num, "a")

	new monster = pick_monster(players, num)
	if (!monster)
		return

	// The player's own zombie class choice is restored for later rounds
	new own = zp_class_zombie_get_next(monster)
	zp_class_zombie_set_next(monster, zp_class_zombie_get_id("G-Virus Monster"))
	zp_core_infect(monster, monster)
	zp_class_zombie_set_next(monster, own == ZP_INVALID_ZOMBIE_CLASS ? 0 : own)
	set_user_health(monster, max(get_user_health(monster), GMONSTER_HP_PER_PLAYER * num))

	for (new i = 0; i < num; i++)
	{
		if (players[i] != monster)
			cs_set_player_team(players[i], CS_TEAM_CT)
	}

	new name[32]
	get_user_name(monster, name, charsmax(name))
	set_hudmessage(255, 20, 20, -1.0, 0.17, 1, 0.0, 5.0, 1.0, 1.0, -1)
	ShowSyncHudMsg(0, g_hud_sync, "%s is the G-virus Monster !!!", name)
}

// Random player who is not a leader. Falls back to a leader when there is nobody else.
pick_monster(const players[], num)
{
	new candidates[32], count, name[32]

	for (new i = 0; i < num; i++)
	{
		zp_class_human_get_real_name(zp_class_human_get_current(players[i]), name, charsmax(name))
		if (!equal(name, "RPD Leon Kennedy") && !equal(name, "Claire Redfield") && !equal(name, "Ada Wong"))
			candidates[count++] = players[i]
	}

	if (count)
		return candidates[random(count)]

	return num ? players[random(num)] : 0
}
