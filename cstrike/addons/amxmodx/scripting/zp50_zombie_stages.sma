/*================================================================================

	---------------------------------------------------
	-*- [ZP] Zombie Stages: N-1/N-2 and G-1/G-2/G-3 -*-
	---------------------------------------------------

	Stage rules from TODO.md:
	- Below 1000 HP N-1 becomes N-2, G-1 becomes G-2 and G-2 becomes G-3.
	- Each new stage starts with full HP again and plays a warning siren. For a few
	  seconds it runs faster and takes no damage; G glows magenta (trailer).
	- A lethal hit on G-1 or G-2 also evolves it.
	- Messages about Nemesis are red, about the G-Monster purple.
	- N-1: claws take HP only, AP does not protect. N-2: claws take as much AP as HP,
	  with a small chance to one-shot a human, AP or not.
	- G-1: claws take AP first, with a big chance to one-shot. The trailer shows the
	  strike being blocked; that AP blocks it, and is used up by it, is a guess.
	- G-2: claws take AP only, x3. A human with no AP left is infected on the next hit.
	- G-3: claws take HP only, x3, and the human dies instead of turning.
	- Only frost grenades thrown by Leon or Claire freeze Nemesis and the G-Monster.
	The chances and where the multipliers apply are guesses. Each new stage fires
	tig_fw_zombie_stage(id, stage): zp50_nemesis_moves and zp50_gvirus_monster do
	the models, sounds and weapons.

	Must load before zp50_human_armor, or the multipliers never reach the armor.

================================================================================*/

#include <amxmodx>
#include <fun>
#include <hamsandwich>
#include <cs_maxspeed_api>
#include <zp50_core>
#include <zp50_class_human>
#include <zp50_class_zombie>
#include <zp50_class_nemesis>
#include <zp50_class_survivor>
#include <zp50_gamemodes>

// Not from the include: it declares zp_fw_grenade_frost_pre without the attacker
native zp_grenade_frost_get(id)
native zp_grenade_frost_set(id, set = true)

#define STAGE_HP 1000              // TODO: the next stage starts below this
#define EVOLVE_SAFE(%1) float(%1 * 2 - 1) // trailer: about 3 s for G-2, 5 s for G-3
#define EVOLVE_SPEED 1.3           // guess: same as the berserk
#define TASK_EVOLVE 100
#define SOUND_WARNING "zombie_plague/TIG_SOUND/klaxon1.wav"
#define NEMESIS_ONESHOT 10         // guess: percent
#define G1_ONESHOT 50              // guess: percent
#define G2_AP_MULT 3.0             // TODO: AP drain x3
#define G3_HP_MULT 3.0             // TODO: HP drain x3

new g_zclass_gvirus
new g_stage[33] // 1 = N-1 or G-1, 2 = N-2 or G-2, 3 = G-3
new g_max_hp[33]
new Float:g_safe_until[33]
new Float:g_speed[33] // when it became a boss
new g_fw_stage, g_hud_strike
new g_pierced, g_pierced_ap, g_pierced_hp, bool:g_drain_ap, bool:g_no_infect // the claw hit going past AP

public plugin_precache() precache_sound(SOUND_WARNING)

public plugin_init()
{
	register_plugin("[ZP] Zombie Stages", "1.0", "TIG")

	RegisterHam(Ham_TraceAttack, "player", "fw_TraceAttack_Pre")
	RegisterHam(Ham_TakeDamage, "player", "fw_TakeDamage_Pre")
	RegisterHam(Ham_TakeDamage, "player", "fw_TakeDamage_Post", 1)
	RegisterHam(Ham_Killed, "player", "fw_Killed_Pre")

	g_fw_stage = CreateMultiForward("tig_fw_zombie_stage", ET_IGNORE, FP_CELL, FP_CELL)
	g_hud_strike = CreateHudSyncObj()
}

public plugin_natives()
{
	register_native("tig_zombie_stage_get", "native_stage_get")
	register_native("tig_zombie_safe", "native_safe")
}

public native_safe(plugin, params) return is_safe(get_param(1))

// 0 for humans and normal zombies
public native_stage_get(plugin, params)
{
	new id = get_param(1)
	return is_nemesis_zombie(id) || is_g_zombie(id) ? g_stage[id] : 0
}

// Classes are registered in plugin_precache of the class plugins, so look them up here
public plugin_cfg()
{
	g_zclass_gvirus = zp_class_zombie_get_id("G-Virus Monster")
}

public zp_fw_core_infect_post(id, attacker)
{
	reset_player(id)
	if (is_nemesis_zombie(id) || is_g_zombie(id))
	{
		g_speed[id] = get_user_maxspeed(id)
		set_stage(id, 1)
	}
}

public zp_fw_core_cure_post(id, attacker) reset_player(id)
public client_disconnected(id) reset_player(id)

reset_player(id)
{
	g_stage[id] = 0
	g_max_hp[id] = 0
	g_safe_until[id] = 0.0
	if (remove_task(id + TASK_EVOLVE) && is_user_connected(id))
		set_user_rendering(id)
}

set_stage(id, stage)
{
	if (stage <= g_stage[id])
		return

	g_stage[id] = stage
	if (stage > 1)
	{
		set_user_health(id, max(g_max_hp[id], STAGE_HP))
		client_cmd(0, "spk ^"%s^"", SOUND_WARNING)
		// A director message: in a fight the 4 normal channels are all taken, and this one was lost
		set_dhudmessage(255, 0, is_nemesis_zombie(id) ? 0 : 255, -1.0, is_nemesis_zombie(id) ? 0.19 : 0.23, 1, 0.0, 4.0, 0.5, 0.5)
		show_dhudmessage(0, "%s-%d Detected !!!", is_nemesis_zombie(id) ? "N" : "G", stage)

		if (zp_grenade_frost_get(id))
			zp_grenade_frost_set(id, false)
		g_safe_until[id] = get_gametime() + EVOLVE_SAFE(stage)
		cs_set_player_maxspeed_auto(id, g_speed[id] * EVOLVE_SPEED)
		if (is_g_zombie(id)) // Nemesis always glows red
			set_user_rendering(id, kRenderFxGlowShell, 255, 0, 255, kRenderNormal, 25)
		remove_task(id + TASK_EVOLVE)
		set_task(EVOLVE_SAFE(stage), "end_evolve", id + TASK_EVOLVE)
	}

	new ret
	ExecuteForward(g_fw_stage, ret, id, stage)
}

// ponytail: a berserk N-1 was still in when it evolved loses its speed here. Add the two up if that matters.
public end_evolve(taskid)
{
	new id = taskid - TASK_EVOLVE
	cs_set_player_maxspeed_auto(id, g_speed[id])
	if (is_g_zombie(id))
		set_user_rendering(id)
}

strike_alert(id, const text[])
{
	set_hudmessage(255, 0, is_nemesis_zombie(id) ? 0 : 255, -1.0, 0.29, 1, 0.0, 4.0, 0.5, 0.5)
	ShowSyncHudMsg(0, g_hud_strike, "%s-%d %s", is_nemesis_zombie(id) ? "N" : "G", g_stage[id], text)
}

// zp_nemesis_grenade_frost is 1, so ZP itself does not block the freeze
public zp_fw_grenade_frost_pre(id, attacker)
{
	if (!is_nemesis_zombie(id) && !is_g_zombie(id))
		return PLUGIN_CONTINUE

	return is_frost_leader(attacker) && get_gametime() >= g_safe_until[id] ? PLUGIN_CONTINUE : PLUGIN_HANDLED
}

bool:is_frost_leader(id)
{
	if (!is_user_connected(id) || zp_core_is_zombie(id))
		return false

	new classid = zp_class_human_get_current(id)
	return classid == zp_class_human_get_id("RPD Leon Kennedy") || classid == zp_class_human_get_id("Claire Redfield")
}

bool:is_nemesis_zombie(id)
{
	return zp_core_is_zombie(id) && zp_class_nemesis_get(id)
}

bool:is_g_zombie(id)
{
	return zp_core_is_zombie(id) && zp_class_zombie_get_current(id) == g_zclass_gvirus
}

// The G line belongs to the G-Monster mode, which sets it as the next class. While it does,
// block every other class too, because ZP makes bots pick a random available class.
public zp_fw_class_zombie_select_pre(id, classid)
{
	if (zp_class_zombie_get_next(id) == g_zclass_gvirus)
		return classid == g_zclass_gvirus ? ZP_CLASS_AVAILABLE : ZP_CLASS_NOT_AVAILABLE

	return classid == g_zclass_gvirus ? ZP_CLASS_DONT_SHOW : ZP_CLASS_AVAILABLE
}

// Evolving: no damage and no push. ZP's knockback skips a blocked hit.
bool:is_safe(id) return get_gametime() < g_safe_until[id]

public fw_TraceAttack_Pre(victim) return is_safe(victim) ? HAM_SUPERCEDE : HAM_IGNORED

public fw_TakeDamage_Pre(victim, inflictor, attacker, Float:damage, damage_type)
{
	if (is_safe(victim))
		return HAM_SUPERCEDE
	g_max_hp[victim] = max(g_max_hp[victim], get_user_health(victim))

	// Claws only: a rocket is its own inflictor
	if (!is_user_alive(attacker) || attacker == victim || inflictor != attacker || zp_gamemodes_get_current() == ZP_NO_GAME_MODE)
		return HAM_IGNORED

	if (!zp_core_is_zombie(attacker) || zp_core_is_zombie(victim))
		return HAM_IGNORED

	new bool:nemesis = is_nemesis_zombie(attacker)
	if (!nemesis && !is_g_zombie(attacker))
		return HAM_IGNORED

	new stage = g_stage[attacker]

	new bool:strike = stage == (nemesis ? 2 : 1) && random_num(1, 100) <= (nemesis ? NEMESIS_ONESHOT : G1_ONESHOT)

	if (strike)
	{
		if (!nemesis && get_user_armor(victim) > 0)
		{
			set_user_armor(victim, 0)
			strike_alert(attacker, "的致命一擊被擋住")
			return HAM_SUPERCEDE
		}
		SetHamParamFloat(4, 9999.0)
		strike_alert(attacker, "使用致命一擊")
	}
	else if (!nemesis && stage == 2)
	{
		// No AP left: this hit infects. The last human dies instead, so the round can end.
		if (get_user_armor(victim) <= 0 && zp_core_get_human_count() > 1 && !zp_class_survivor_get(victim))
		{
			zp_core_infect(victim, attacker)
			return HAM_SUPERCEDE
		}

		if (get_user_armor(victim) > 0)
			SetHamParamFloat(4, damage * G2_AP_MULT)
	}
	else if (stage == 3)
		SetHamParamFloat(4, damage * G3_HP_MULT)

	if (nemesis || strike || stage == 3)
		pierce(victim, nemesis && stage == 2)

	return HAM_HANDLED
}

// This hit takes HP and can kill. zp50_human_armor blocks HP loss while there is AP, and
// zp50_gamemodes infects instead of killing, so turn both off until the hit is over.
pierce(victim, bool:drain_ap)
{
	g_pierced = victim
	g_pierced_ap = get_user_armor(victim)
	g_pierced_hp = get_user_health(victim)
	g_drain_ap = drain_ap
	set_user_armor(victim, 0)

	g_no_infect = bool:zp_gamemodes_get_allow_infect()
	if (g_no_infect)
		zp_gamemodes_set_allow_infect(false)
}

// A hurt zombie moves up when its HP falls below the threshold. N-line stops at N-2.
public fw_TakeDamage_Post(victim, inflictor, attacker, Float:damage, damage_type)
{
	if (g_pierced == victim)
	{
		g_pierced = 0
		// The kill may have ended the round, and ZP then turned infection off itself
		if (g_no_infect && zp_gamemodes_get_current() != ZP_NO_GAME_MODE)
			zp_gamemodes_set_allow_infect(true)
		if (is_user_alive(victim) && !zp_core_is_zombie(victim))
			set_user_armor(victim, max(g_pierced_ap - (g_drain_ap ? g_pierced_hp - get_user_health(victim) : 0), 0))
	}

	if (!is_user_alive(victim) || !zp_core_is_zombie(victim))
		return HAM_IGNORED

	// g_max_hp: a small server can give a boss less than STAGE_HP to start with
	if (get_user_health(victim) >= min(STAGE_HP, g_max_hp[victim] / 2))
		return HAM_IGNORED

	if (is_g_zombie(victim))
		set_stage(victim, min(g_stage[victim] + 1, 3))
	else if (is_nemesis_zombie(victim))
		set_stage(victim, 2)

	return HAM_IGNORED
}

// Only G-3 dies when its HP runs out (TODO.md). One big hit must not skip the stages before it.
public fw_Killed_Pre(victim, attacker, shouldgib)
{
	if (!is_g_zombie(victim) || attacker == victim || !is_user_connected(attacker) || !(1 <= g_stage[victim] <= 2))
	{
		reset_player(victim)
		return HAM_IGNORED
	}

	set_stage(victim, g_stage[victim] + 1)
	return HAM_SUPERCEDE
}
