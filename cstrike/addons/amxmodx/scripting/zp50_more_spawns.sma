/*================================================================================

	------------------------
	-*- [ZP] More Spawns -*-
	------------------------

	Some maps have only one or two spawn points, and the game lets no more players
	into a team than it has spawn points. This fills each team up to 16: it walks
	out from the existing points in small steps and adds a point on every free bit
	of floor it can reach. The game and YaPB count the points as soon as the map is
	loaded, before plugin_init, so this runs right after the map's last spawn point.

================================================================================*/

#include <amxmodx>
#include <fakemeta>

#define TEAM_SPAWNS 16
#define STEP 41.0       // a player is 32 wide
#define SPACING 82.0    // closer than 80 the game kills whoever stands there to make room
#define STEP_UP 18.0    // what a player can walk up
#define MAX_DROP 40.0

new const g_classes[][] = { "info_player_start", "info_player_deathmatch" }

new Float:g_points[600][3], g_num // floor the walk has reached
new Float:g_spawns[128][3], g_spawn_num

new g_left, g_fw_spawn

public plugin_precache()
{
	// Read how many spawn points the map has from its list of entities, which is plain text
	new map[64], line[128], start, size
	get_mapname(map, charsmax(map))
	format(map, charsmax(map), "maps/%s.bsp", map)
	new file = fopen(map, "rb")
	if (!file)
		return
	fseek(file, 4, SEEK_SET)
	fread(file, start, BLOCK_INT)
	fread(file, size, BLOCK_INT)
	fseek(file, start, SEEK_SET)
	while (ftell(file) < start + size && fgets(file, line, charsmax(line)))
		for (new c = 0; c < 2; c++)
			if (contain(line, g_classes[c]) >= 0)
				g_left++
	fclose(file)

	if (g_left)
		g_fw_spawn = register_forward(FM_Spawn, "fw_spawn_post", 1)
}

public plugin_init() register_plugin("[ZP] More Spawns", "1.0", "TIG")

public fw_spawn_post(ent)
{
	if (!pev_valid(ent)) // some entities remove themselves
		return

	new class[32]
	pev(ent, pev_classname, class, charsmax(class))
	if ((equal(class, g_classes[0]) || equal(class, g_classes[1])) && --g_left == 0)
	{
		unregister_forward(FM_Spawn, g_fw_spawn, 1)
		fill()
	}
}

// ponytail: does not look for trigger_hurt or teleports, add a check when a map has one next to its spawn
fill()
{
	new count[2], ent, Float:angles[3]
	for (new c = 0; c < 2; c++)
	{
		ent = -1
		while ((ent = engfunc(EngFunc_FindEntityByString, ent, "classname", g_classes[c])) && g_spawn_num < sizeof g_spawns)
		{
			pev(ent, pev_angles, angles)
			pev(ent, pev_origin, g_points[g_num])
			drop(g_points[g_num], 512.0) // some maps let you fall in from high up
			g_spawns[g_spawn_num++] = g_points[g_num++]
			count[c]++
		}
	}

	new old = g_spawn_num, c, Float:at[3]
	for (new i = 0; i < g_num; i++)
	{
		for (new dir = 0; dir < 4; dir++)
		{
			c = count[0] <= count[1] ? 0 : 1
			if (count[c] >= TEAM_SPAWNS || g_num == sizeof g_points || g_spawn_num == sizeof g_spawns)
			{
				i = g_num
				break
			}

			at = g_points[i]
			at[dir / 2] += dir % 2 ? STEP : -STEP
			if (!find_floor(g_points[i], at) || is_near(at, g_points, g_num, STEP - 1.0))
				continue
			g_points[g_num++] = at
			if (is_near(at, g_spawns, g_spawn_num, SPACING - 1.0))
				continue

			g_spawns[g_spawn_num++] = at
			ent = engfunc(EngFunc_CreateNamedEntity, engfunc(EngFunc_AllocString, g_classes[c]))
			engfunc(EngFunc_SetOrigin, ent, at)
			set_pev(ent, pev_angles, angles)
			dllfunc(DLLFunc_Spawn, ent)
			count[c]++
		}
	}

	if (g_spawn_num > old)
		log_amx("Added %d spawn points: %d for humans, %d for zombies", g_spawn_num - old, count[0], count[1])
}

bool:is_near(const Float:at[3], const Float:points[][3], num, Float:range)
{
	for (new i = 0; i < num; i++)
		if (get_distance_f(at, points[i]) < range)
			return true
	return false
}

// Can a player walk from one point to the other? Moves "to" onto the floor
bool:find_floor(const Float:from[3], Float:to[3])
{
	new Float:start[3], Float:fraction
	start = from
	start[2] += STEP_UP
	to[2] += STEP_UP
	engfunc(EngFunc_TraceHull, start, to, IGNORE_MONSTERS, HULL_HUMAN, 0, 0)
	get_tr2(0, TR_flFraction, fraction)
	if (fraction < 1.0 || get_tr2(0, TR_StartSolid) || get_tr2(0, TR_AllSolid))
		return false

	return drop(to, STEP_UP + MAX_DROP)
}

bool:drop(Float:at[3], Float:height)
{
	new Float:down[3], Float:fraction
	down = at
	down[2] -= height
	engfunc(EngFunc_TraceHull, at, down, IGNORE_MONSTERS, HULL_HUMAN, 0, 0)
	get_tr2(0, TR_flFraction, fraction)
	if (fraction == 1.0 || get_tr2(0, TR_StartSolid))
		return false
	get_tr2(0, TR_vecEndPos, at)
	at[2] += 1.0
	return true
}
