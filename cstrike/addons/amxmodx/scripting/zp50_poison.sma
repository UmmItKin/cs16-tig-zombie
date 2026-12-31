/*================================================================================

	------------------------------------
	-*- [ZP] Poison Before Infection -*-
	------------------------------------

	A zombie claw takes AP first. With no AP left it takes HP and poisons: the
	screen slowly pulses purple, the human glows purple, and HP ticks away. Every
	tick has a hurt sound (owner's 2021 remake) and a stumble, like a bullet hit.
	Only when HP runs out does the human turn into a zombie. AGH999, the gold
	herb or 501 AP are the cure.

	The G-virus grenade gives the deadly kind (TiG notes): it does not wear off,
	and kills below 30 HP.

	Infection bombs and G-2 still infect at once when there is no AP.

	Must load after zp50_zombie_stages, for its damage multipliers, and before
	zp50_gamemodes, which infects inside the same damage hook.

================================================================================*/

#include <amxmodx>
#include <fakemeta>
#include <fun>
#include <hamsandwich>
#include <screenfade_util>
#include <zp50_core>
#include <zp50_gamemodes>
#include <zp50_class_survivor>

#define POISON_DAMAGE 3    // guess: HP per second
#define POISON_SECONDS 10  // guess: starts again with every hit
#define CURE_AP 501        // TiG notes
#define DEADLY_HP 30       // TiG notes
#define TASK_POISON 200
#define OFFSET_PAINSHOCK 108 // same as zp50_human_armor

new g_purple[3] = { 160, 0, 200 }
new const g_hurt[][] = { "player/pl_pain4.wav", "player/pl_pain5.wav" } // CS sounds

new g_poison[33] // seconds left
new g_poisoner[33]
new g_beat[33]    // counts the seconds, for the pulse
new bool:g_deadly[33]
new g_claw_victim, g_claw_hp, Float:g_claw_damage // the claw hit being handled right now

public plugin_precache()
{
	for (new i = 0; i < sizeof g_hurt; i++)
		precache_sound(g_hurt[i])
}

public plugin_init()
{
	register_plugin("[ZP] Poison Before Infection", "1.0", "TIG")

	RegisterHam(Ham_TakeDamage, "player", "fw_TakeDamage_Pre")
	RegisterHam(Ham_TakeDamage, "player", "fw_TakeDamage_Post", 1)
	RegisterHam(Ham_Killed, "player", "fw_Killed_Post", 1)
}

public plugin_natives()
{
	register_native("tig_poison_add", "native_poison_add")
	register_native("tig_poison_cure", "native_poison_cure")
	register_native("tig_poison_get", "native_poison_get")
}

public native_poison_add(plugin, params)
{
	new id = get_param(1)
	if (params >= 3 && get_param(3))
		g_deadly[id] = true
	poison(id, get_param(2))
}
public native_poison_cure(plugin, params) cure_poison(get_param(1))
public native_poison_get(plugin, params) return g_poison[get_param(1)]

public zp_fw_core_infect(id, attacker) cure_poison(id)
public zp_fw_core_cure(id, attacker) cure_poison(id)
public client_disconnected(id) cure_poison(id)
public fw_Killed_Post(id) cure_poison(id)

/* ---------- Claws ---------- */

public fw_TakeDamage_Pre(victim, inflictor, attacker, Float:damage, damage_type)
{
	g_claw_victim = 0
	if (inflictor != attacker || attacker == victim || !is_user_alive(attacker) || !zp_core_is_zombie(attacker) || zp_core_is_zombie(victim))
		return

	g_claw_victim = victim
	g_claw_hp = get_user_health(victim)
	g_claw_damage = damage
}

// ZP wants to infect because of the claw hit: take HP instead, as long as there is enough
public zp_fw_core_infect_pre(id, attacker)
{
	if (id != g_claw_victim)
		return PLUGIN_CONTINUE

	new hp = g_claw_hp - max(floatround(g_claw_damage), 1)
	if (hp <= 0)
		return PLUGIN_CONTINUE

	set_user_health(id, hp)
	return PLUGIN_HANDLED
}

public fw_TakeDamage_Post(victim, inflictor, attacker, Float:damage, damage_type)
{
	if (victim != g_claw_victim)
		return

	g_claw_victim = 0
	if (is_user_alive(victim) && !zp_core_is_zombie(victim) && get_user_armor(victim) <= 0 && get_user_health(victim) < g_claw_hp)
		poison(victim, attacker)
}

/* ---------- Poison ---------- */

poison(id, attacker)
{
	g_poison[id] = POISON_SECONDS
	g_poisoner[id] = attacker
	set_user_rendering(id, kRenderFxGlowShell, 255, 0, 255, kRenderNormal, 25)

	if (!task_exists(id + TASK_POISON))
	{
		set_task(1.0, "poison_tick", id + TASK_POISON, _, _, "b")
		pulse(id, FFADE_OUT)
	}
}

// One second into purple, one second out of it
pulse(id, direction)
{
	UTIL_ScreenFade(id, g_purple, 1.0, 0.3, 110, direction)
}

public poison_tick(taskid)
{
	new id = taskid - TASK_POISON

	if (get_user_armor(id) >= CURE_AP)
	{
		cure_poison(id)
		return
	}

	if (!g_deadly[id])
		g_poison[id]--
	g_beat[id]++
	pulse(id, g_beat[id] % 2 ? FFADE_IN : FFADE_OUT)

	new hp = get_user_health(id) - POISON_DAMAGE
	if (g_deadly[id] && hp < DEADLY_HP)
	{
		new killer = g_poisoner[id]
		ExecuteHamB(Ham_Killed, id, is_user_connected(killer) ? killer : id, 0)
		return
	}
	if (hp <= 0 && can_be_infected(id))
	{
		new attacker = g_poisoner[id]
		zp_core_infect(id, is_user_connected(attacker) && zp_core_is_zombie(attacker) ? attacker : 0)
		return
	}

	// ponytail: poison alone never kills where infection is off, so nobody needs the frag for it
	set_user_health(id, max(hp, 1))
	set_pdata_float(id, OFFSET_PAINSHOCK, 0.5)
	emit_sound(id, CHAN_BODY, g_hurt[random(sizeof g_hurt)], 1.0, ATTN_NORM, 0, PITCH_NORM) // not the voice channel: that would cut off "Reloading!"
	if (g_poison[id] <= 0)
		cure_poison(id)
}

// Same rules as ZP's own claw infection: not the last human, not the survivor
bool:can_be_infected(id)
{
	return zp_gamemodes_get_allow_infect() && zp_core_get_human_count() > 1 && !zp_class_survivor_get(id)
}

cure_poison(id)
{
	if (!g_poison[id] && !task_exists(id + TASK_POISON))
		return

	g_poison[id] = 0
	g_beat[id] = 0
	g_deadly[id] = false
	remove_task(id + TASK_POISON)
	if (is_user_connected(id))
	{
		set_user_rendering(id)
		UTIL_ScreenFade(id, g_purple, 0.5, 0.0, 60)
	}
}
