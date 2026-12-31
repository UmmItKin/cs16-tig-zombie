/*================================================================================

	---------------------------------------
	-*- [ZP] Walk Through Your Own Side -*-
	---------------------------------------

	Zombies walk through zombies and humans through humans. Bullets and claws
	still hit them: the others are only not solid while a player's own move runs.

	Two players inside each other can become enemies when one is infected. Such
	a pair stays passable until it is apart, or both would be stuck. Enemies who
	only run into each other never become passable.

================================================================================*/

#include <amxmodx>
#include <fakemeta>
#include <zp50_core>

new g_ghosts    // one bit per player that is not solid right now
new g_side[33]  // last frame: 0 = dead, 1 = human, 2 = zombie
new g_stuck[33] // one bit per enemy this player was inside of when they became enemies

public plugin_init()
{
	register_plugin("[ZP] Semiclip", "1.0", "TIG")

	register_forward(FM_StartFrame, "fw_StartFrame")
	register_forward(FM_PlayerPreThink, "fw_PreThink")
	register_forward(FM_PlayerPostThink, "fw_PostThink")
	register_forward(FM_AddToFullPack, "fw_AddToFullPack_Post", 1)
}

// Check positions here and not in PreThink: there the engine has moved everyone else back
// in time (lag compensation), so a chaser would look like it is inside the one it chases.
public fw_StartFrame()
{
	new side[33]
	for (new i = 1; i <= MaxClients; i++)
		side[i] = is_user_alive(i) ? 1 + zp_core_is_zombie(i) : 0

	for (new i = 1; i < MaxClients; i++)
	{
		for (new j = i + 1; j <= MaxClients; j++)
		{
			if (!side[i] || !side[j] || side[i] == side[j])
				continue
			if (side[i] == g_side[i] && side[j] == g_side[j] && !(g_stuck[i] & (1 << (j & 31))))
				continue

			if (is_inside(i, j))
			{
				g_stuck[i] |= 1 << (j & 31)
				g_stuck[j] |= 1 << (i & 31)
			}
			else
			{
				g_stuck[i] &= ~(1 << (j & 31))
				g_stuck[j] &= ~(1 << (i & 31))
			}
		}
	}
	g_side = side
}

public fw_PreThink(id)
{
	restore()
	if (!is_user_alive(id))
		return FMRES_IGNORED

	for (new i = 1; i <= MaxClients; i++)
	{
		if (i == id || !is_user_alive(i) || !can_pass(id, i))
			continue

		set_pev(i, pev_solid, SOLID_NOT)
		g_ghosts |= 1 << (i & 31)
	}
	return FMRES_IGNORED
}

// The move is over. Weapons fire after this.
public fw_PostThink(id)
{
	restore()
	return FMRES_IGNORED
}

restore()
{
	for (new i = 1; g_ghosts && i <= MaxClients; i++)
	{
		if (!(g_ghosts & (1 << (i & 31))))
			continue

		g_ghosts &= ~(1 << (i & 31))
		if (is_user_alive(i))
			set_pev(i, pev_solid, SOLID_SLIDEBOX)
	}
}

// The client predicts its own move, so it has to know too
public fw_AddToFullPack_Post(es, e, ent, host, flags, player, set)
{
	if (player && ent != host && get_orig_retval() && is_user_alive(host) && is_user_alive(ent) && can_pass(host, ent))
		set_es(es, ES_Solid, SOLID_NOT)
	return FMRES_IGNORED
}

bool:can_pass(id, other)
{
	return zp_core_is_zombie(id) == zp_core_is_zombie(other) || (g_stuck[id] & (1 << (other & 31))) != 0
}

// Touching is not inside
bool:is_inside(id, other)
{
	new Float:origin[2][3], Float:mins[2][3], Float:maxs[2][3], pair[2]
	pair[0] = id
	pair[1] = other
	for (new i = 0; i < 2; i++)
	{
		pev(pair[i], pev_origin, origin[i])
		pev(pair[i], pev_mins, mins[i])
		pev(pair[i], pev_maxs, maxs[i])
	}
	for (new i = 0; i < 3; i++)
	{
		if (origin[0][i] + mins[0][i] >= origin[1][i] + maxs[1][i] || origin[1][i] + mins[1][i] >= origin[0][i] + maxs[0][i])
			return false
	}
	return true
}
