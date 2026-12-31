/*================================================================================

	---------------------------------------
	-*- [ZP] Walk Through Your Own Side -*-
	---------------------------------------

	Zombies walk through zombies and humans through humans. Bullets and claws
	still hit them: the others are only not solid while a player's own move runs.

	Two players inside each other can become enemies when one is infected. Such
	a pair stays passable until it is apart, or both would be stuck.

================================================================================*/

#include <amxmodx>
#include <fakemeta>
#include <zp50_core>

new g_ghosts // one bit per player that is not solid right now

public plugin_init()
{
	register_plugin("[ZP] Semiclip", "1.0", "TIG")

	register_forward(FM_PlayerPreThink, "fw_PreThink")
	register_forward(FM_PlayerPostThink, "fw_PostThink")
	register_forward(FM_AddToFullPack, "fw_AddToFullPack_Post", 1)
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
	if (zp_core_is_zombie(id) == zp_core_is_zombie(other))
		return true

	// Enemies: only while their boxes are inside each other. Touching is not inside.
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
