/*================================================================================

	---------------------------
	-*- [ZP] Rock the Vote -*-
	---------------------------

	Say rtv to ask for another map (TiG notes and an old screenshot). With enough
	players asking, the stock amx_votemap runs the vote and changes the map.

================================================================================*/

#include <amxmodx>
#include <amxmisc>
#include <fakemeta>

#define RTV_RATIO 0.6 // guess: share of the players, bots not counted

const OFFSET_CSMENUCODE = 205

new g_asked // one bit per player

public plugin_init()
{
	register_plugin("[ZP] Rock the Vote", "1.0", "TIG")
	register_clcmd("say rtv", "cmd_rtv")
	register_clcmd("say /rtv", "cmd_rtv")
}

public client_disconnected(id) g_asked &= ~(1 << (id & 31))

public cmd_rtv(id)
{
	new bit = 1 << (id & 31), bool:again = !!(g_asked & bit)
	g_asked |= bit

	new players[32], num, asked, name[32]
	get_players(players, num, "ch")
	for (new i = 0; i < num; i++)
	{
		if (g_asked & (1 << (players[i] & 31)))
			asked++
	}

	new missing = max(floatround(num * RTV_RATIO, floatround_ceil) - asked, 0)
	get_user_name(id, name, charsmax(name))
	client_print_color(again ? id : 0, print_team_default, "^4[iGamers] %s 已經建議發起轉場投票，現還需要多 %d 名玩家的建議。", name, missing)

	if (!missing)
		start_vote()
	return PLUGIN_CONTINUE
}

// Four other maps of maps.ini at random, amx_votemap takes no more
start_vote()
{
	g_asked = 0

	new path[96], line[64], map[32], current[32], picks[4][32], seen
	get_configsdir(path, charsmax(path))
	add(path, charsmax(path), "/maps.ini")
	get_mapname(current, charsmax(current))

	new file = fopen(path, "rt")
	if (!file)
		return

	while (fgets(file, line, charsmax(line)))
	{
		if (line[0] == ';' || !parse(line, map, charsmax(map)) || equali(map, current) || !is_map_valid(map))
			continue

		// Map number n replaces one of the four with a chance of 4/n, so all are equally likely
		new slot = seen < sizeof picks ? seen : random(seen + 1)
		seen++
		if (slot < sizeof picks)
			copy(picks[slot], charsmax(picks[]), map)
	}
	fclose(file)

	// Fix for AMXX custom menus: an open buy menu would take the vote's keys
	new players[32], num
	get_players(players, num)
	for (new i = 0; i < num; i++)
		set_pdata_int(players[i], OFFSET_CSMENUCODE, 0)

	server_cmd("amx_votemap %s %s %s %s", picks[0], picks[1], picks[2], picks[3])
}
