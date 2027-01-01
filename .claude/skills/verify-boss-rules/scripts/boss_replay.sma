// Test only, never on the owner's server: sets HP and AP, then lets the real plugins handle the hit.
// scripts/replay loads it into the private server of verify-tig-zombie.

#include <amxmodx>
#include <cstrike>
#include <fakemeta>
#include <fun>
#include <hamsandwich>
#include <zp50_core>
#include <zp50_gamemodes>
#include <zp50_class_nemesis>
#include <zp50_ammopacks>

native tig_zombie_stage_get(id)
native tig_gmonster_make(id, players)
native tig_poison_cure(id)

const m_pActiveItem = 373

new g_boss, g_follow, g_shot[16], g_flying, Float:g_home[3] // the scene of br_throw and br_rocket

public plugin_init()
{
	register_plugin("TIG boss replay", "1.0", "TIG")
	register_forward(FM_PlayerPreThink, "fw_PreThink")
	register_srvcmd("br_claws", "cmd_claws")
	register_srvcmd("br_evolve", "cmd_evolve")
	register_srvcmd("br_boss", "cmd_boss")
	register_srvcmd("br_set", "cmd_set")
	register_srvcmd("br_hit", "cmd_hit")
	register_srvcmd("br_throw", "cmd_throw")
	register_srvcmd("br_rocket", "cmd_rocket")
	register_srvcmd("br_air", "cmd_air")
	register_srvcmd("br_win", "cmd_win")
	register_srvcmd("br_last", "cmd_last")
}

arg(n)
{
	new text[16]
	read_argv(n, text, charsmax(text))
	return str_to_num(text)
}

bool:is_human(id) return is_user_alive(id) && !zp_core_is_zombie(id)
bool:is_poisoned(id) return pev(id, pev_renderfx) == kRenderFxGlowShell

// One real claw hit: the same Ham call the game makes, through every plugin
hit(victim, attacker, Float:damage)
{
	new hp = get_user_health(victim), ap = get_user_armor(victim), poison = is_poisoned(victim)
	new allow = zp_gamemodes_get_allow_infect(), others = zp_core_get_human_count() - 1
	ExecuteHamB(Ham_TakeDamage, victim, attacker, attacker, damage, DMG_BULLET | DMG_NEVERGIB)
	new alive = is_user_alive(victim)
	server_print("BR hp=%d>%d ap=%d>%d end=%s poison=%d>%d allow=%d>%d others=%d mode=%d", hp, alive ? get_user_health(victim) : 0, ap, get_user_armor(victim),
		!alive ? "dead" : zp_core_is_zombie(victim) ? "zombie" : "human", poison, alive && is_poisoned(victim), allow, zp_gamemodes_get_allow_infect(), others, zp_gamemodes_get_current())
}

// br_claws <attacker> <count>: random humans, HP, AP and damage
public cmd_claws()
{
	new attacker = arg(1)
	for (new i = arg(2); i > 0; i--)
	{
		new humans[32], num
		for (new id = 1; id <= MaxClients; id++)
		{
			if (!is_user_connected(id) || id == attacker)
				continue
			if (!is_user_alive(id))
				ExecuteHamB(Ham_CS_RoundRespawn, id)
			if (is_user_alive(id) && zp_core_is_zombie(id) && !tig_zombie_stage_get(id))
				zp_core_force_cure(id)
			if (is_human(id))
				humans[num++] = id
		}
		new victim = humans[random(num)]
		tig_poison_cure(victim)
		set_user_health(victim, random_num(1, 150))
		set_user_armor(victim, random(3) ? random_num(1, 200) : 0)
		hit(victim, attacker, random_float(1.0, 60.0))
	}
}

// br_evolve <boss>: the next stage, through the plugin's own rules
public cmd_evolve()
{
	new boss = arg(1), human
	while (!is_human(++human)) {}
	if (zp_class_nemesis_get(boss))
	{
		ExecuteHamB(Ham_TakeDamage, boss, human, human, 1.0, DMG_BULLET)
		set_user_health(boss, 100)
		ExecuteHamB(Ham_TakeDamage, boss, human, human, 2.0, DMG_BULLET)
	}
	else
		ExecuteHamB(Ham_Killed, boss, human, 0)
}

// br_boss <player>: what the admin menu does in a running mode
public cmd_boss() tig_gmonster_make(arg(1), 10)

// br_set <player> <hp> <ap>
public cmd_set()
{
	set_user_health(arg(1), arg(2))
	set_user_armor(arg(1), arg(3))
}

// br_hit <victim> <attacker> <damage>
public cmd_hit() hit(arg(1), arg(2), float(arg(3)))

// br_throw <boss> <human>: throws the G-virus grenade for real
// br_rocket <boss> <human>: the human stands in front of N-1, which as a bot buys and fires on its own
// The human then stays next to what flies, so it cannot miss.
public cmd_throw()
{
	if (!user_has_weapon(arg(1), CSW_HEGRENADE)) // a bot may have thrown its own already
		give_item(arg(1), "weapon_hegrenade")
	play_scene("grenade")
}
public cmd_rocket()
{
	zp_ammopacks_set(arg(1), 100) // a rocket costs 5
	play_scene("tig_rocket")
}

play_scene(const class[])
{
	g_boss = arg(1)
	g_follow = arg(2)
	copy(g_shot, charsmax(g_shot), class)
	g_flying = 0
	pev(g_follow, pev_origin, g_home)
}

// br_air: did the grenade or rocket really fly?
public cmd_air() server_print("BR flying=%d", g_flying)

// This plugin loads before the TIG ones, so the scene is ready when N-1 looks for a target
public fw_PreThink(id)
{
	if (id != g_boss || !is_user_alive(g_follow))
		return

	new ent = -1, Float:origin[3]
	while ((ent = engfunc(EngFunc_FindEntityByString, ent, "classname", g_shot)))
	{
		if (pev(ent, pev_owner) != g_boss)
			continue
		g_flying = ent
		pev(ent, pev_origin, origin)
		engfunc(EngFunc_SetOrigin, g_follow, origin)
		return
	}
	if (g_flying) // it landed: away from the claws again
	{
		g_boss = 0
		engfunc(EngFunc_SetOrigin, g_follow, g_home)
	}
	else if (!is_user_alive(id))
		return
	else if (equal(g_shot, "grenade"))
		hold_and_throw(id)
	else
		stand_in_front(id)
}

hold_and_throw(id)
{
	new weapon = get_pdata_cbase(id, m_pActiveItem, 5)
	if (get_user_weapon(id) != CSW_HEGRENADE)
		engclient_cmd(id, "weapon_hegrenade")
	else if (pev_valid(weapon))
		ExecuteHamB(Ham_Weapon_PrimaryAttack, weapon) // pulls the pin once, the game throws it
}

stand_in_front(id)
{
	new Float:from[3], Float:end[3], Float:dir[3], Float:angle[3], Float:fraction
	pev(id, pev_origin, from)
	for (new turn = 0; turn < 360; turn += 10)
	{
		angle[1] = float(turn)
		angle_vector(angle, ANGLEVECTOR_FORWARD, dir)
		for (new i = 0; i < 3; i++)
			end[i] = from[i] + dir[i] * 340.0
		engfunc(EngFunc_TraceHull, from, end, DONT_IGNORE_MONSTERS, HULL_HUMAN, id, 0)
		get_tr2(0, TR_flFraction, fraction)
		if (fraction < 1.0 && get_tr2(0, TR_pHit) != g_follow)
			continue

		set_pev(id, pev_v_angle, angle)
		for (new i = 0; i < 3; i++)
			end[i] = from[i] + dir[i] * 300.0
		engfunc(EngFunc_SetOrigin, g_follow, end)
		return
	}

	// No room for a rocket here: change places with somebody
	new other = random_num(1, MaxClients)
	if (other == id || other == g_follow || !is_user_alive(other))
		return
	pev(other, pev_origin, end)
	engfunc(EngFunc_SetOrigin, other, from)
	engfunc(EngFunc_SetOrigin, id, end)
}

// br_win <no AP> <low HP>: every zombie dies by the world, so a boss does not evolve, and the humans win.
// Only now: before this, a bot boss claws whoever is near.
public cmd_win()
{
	set_user_armor(arg(1), 0)
	set_user_health(arg(2), 36)
	for (new id = 1; id <= MaxClients; id++)
		if (is_user_alive(id) && zp_core_is_zombie(id))
			user_kill(id)
}

// br_last <human>: everybody else turns
public cmd_last()
{
	for (new id = 1; id <= MaxClients; id++)
		if (id != arg(1) && is_human(id))
			zp_core_infect(id, 0)
}
