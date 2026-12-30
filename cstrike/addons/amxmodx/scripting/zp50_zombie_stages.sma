/*================================================================================

	---------------------------------------------------
	-*- [ZP] Zombie Stages: N-1/N-2 and G-1/G-2/G-3 -*-
	---------------------------------------------------

	Stage rules from TODO.md:
	- Below 1000 HP N-1 becomes N-2 and G-1 becomes G-2. G-2 becomes G-3 below 500 HP
	  (TODO says 1000 for both, which would skip G-2; HP is not reset between stages).
	- N-2 and G-1: a chance to one-shot a human, armor or not.
	- G-2: AP damage x3. A human with no AP left is infected on the next hit.
	- G-3: HP damage x3, and the hit drains AP at the same time.
	- Only frost grenades thrown by Leon or Claire freeze Nemesis and the G-Monster.
	The chance and where the multipliers apply are guesses. Each new stage fires
	tig_fw_zombie_stage(id, stage): zp50_nemesis_moves and zp50_gvirus_monster do
	the models, sounds and weapons.

	Must load before zp50_human_armor, or the multipliers never reach the armor.

================================================================================*/

#include <amxmodx>
#include <fun>
#include <hamsandwich>
#include <zp50_core>
#include <zp50_class_human>
#include <zp50_class_zombie>
#include <zp50_class_nemesis>
#include <zp50_class_survivor>
#include <zp50_gamemodes>

#define STAGE2_HP 1000             // TODO
#define STAGE3_HP 500              // guess: the G-3 class HP
#define ONESHOT_CHANCE 10          // guess: percent
#define G2_AP_MULT 3.0             // TODO: AP drain x3
#define G3_HP_MULT 3.0             // TODO: HP drain x3

new g_zclass_gvirus, g_zclass_gvirus2, g_zclass_gvirus3
new g_stage[33] // 1 = N-1 or G-1, 2 = N-2 or G-2, 3 = G-3
new g_fw_stage, g_hud_alert
new g_g3_victim, g_g3_ap

public plugin_init()
{
	register_plugin("[ZP] Zombie Stages", "1.0", "TIG")

	RegisterHam(Ham_TakeDamage, "player", "fw_TakeDamage_Pre")
	RegisterHam(Ham_TakeDamage, "player", "fw_TakeDamage_Post", 1)

	g_fw_stage = CreateMultiForward("tig_fw_zombie_stage", ET_IGNORE, FP_CELL, FP_CELL)
	g_hud_alert = CreateHudSyncObj()
}

public plugin_natives()
{
	register_native("tig_zombie_stage_get", "native_stage_get")
}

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
	g_zclass_gvirus2 = zp_class_zombie_get_id("G-Virus Monster G-2")
	g_zclass_gvirus3 = zp_class_zombie_get_id("G-Virus Monster G-3")
}

public zp_fw_core_infect_post(id, attacker)
{
	g_stage[id] = 0
	if (is_nemesis_zombie(id) || is_g_zombie(id))
		set_stage(id, 1)
}

set_stage(id, stage)
{
	if (stage <= g_stage[id])
		return

	g_stage[id] = stage
	if (stage > 1)
		alert("%s-%d Detected", is_nemesis_zombie(id) ? "N" : "G", stage)

	new ret
	ExecuteForward(g_fw_stage, ret, id, stage)
}

alert(const text[], const line[], stage)
{
	set_hudmessage(255, 20, 20, -1.0, 0.22, 1, 0.0, 3.0, 0.1, 0.5)
	ShowSyncHudMsg(0, g_hud_alert, text, line, stage)
}

// zp_nemesis_grenade_frost is 1, so ZP itself does not block the freeze
public zp_fw_grenade_frost_pre(id, attacker)
{
	if (!is_nemesis_zombie(id) && !is_g_zombie(id))
		return PLUGIN_CONTINUE

	return is_frost_leader(attacker) ? PLUGIN_CONTINUE : PLUGIN_HANDLED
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

	if (classid == g_zclass_gvirus || classid == g_zclass_gvirus2 || classid == g_zclass_gvirus3)
		return ZP_CLASS_DONT_SHOW

	return ZP_CLASS_AVAILABLE
}

public fw_TakeDamage_Pre(victim, inflictor, attacker, Float:damage, damage_type)
{
	// Claws only: a rocket is its own inflictor
	if (!is_user_alive(attacker) || attacker == victim || inflictor != attacker || zp_gamemodes_get_current() == ZP_NO_GAME_MODE)
		return HAM_IGNORED

	if (!zp_core_is_zombie(attacker) || zp_core_is_zombie(victim))
		return HAM_IGNORED

	new bool:nemesis = is_nemesis_zombie(attacker)
	if (!nemesis && !is_g_zombie(attacker))
		return HAM_IGNORED

	new stage = g_stage[attacker]

	// N-2 and G-1: chance to one-shot a human. Armor would soak the hit, so drop it first.
	if (stage == (nemesis ? 2 : 1) && random_num(1, 100) <= ONESHOT_CHANCE)
	{
		set_user_armor(victim, 0)
		SetHamParamFloat(4, 9999.0)
		alert("%s-%d uses fatal strike", nemesis ? "N" : "G", stage)
		return HAM_HANDLED
	}

	if (nemesis)
		return HAM_IGNORED

	if (stage == 2)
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
	{
		// zp50_human_armor blocks HP loss while there is AP, so hide the AP until this hit is over
		new ap = get_user_armor(victim)
		if (ap > 0)
		{
			g_g3_victim = victim
			g_g3_ap = max(ap - floatround(damage), 0)
			set_user_armor(victim, 0)
		}
		SetHamParamFloat(4, damage * G3_HP_MULT)
	}

	return HAM_HANDLED
}

// A hurt zombie moves up when its HP falls below the threshold. N-line stops at N-2.
public fw_TakeDamage_Post(victim, inflictor, attacker, Float:damage, damage_type)
{
	if (g_g3_victim == victim)
	{
		g_g3_victim = 0
		if (is_user_alive(victim) && !zp_core_is_zombie(victim))
			set_user_armor(victim, g_g3_ap)
	}

	if (!is_user_alive(victim) || !zp_core_is_zombie(victim))
		return HAM_IGNORED

	new hp = get_user_health(victim)

	if (is_g_zombie(victim) && hp < STAGE3_HP)
		set_stage(victim, 3)
	else if ((is_g_zombie(victim) || is_nemesis_zombie(victim)) && hp < STAGE2_HP)
		set_stage(victim, 2)

	return HAM_IGNORED
}
