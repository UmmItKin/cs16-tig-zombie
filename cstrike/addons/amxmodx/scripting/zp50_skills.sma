/*================================================================================

	------------------------
	-*- [ZP] Human Skills -*-
	------------------------

	say /skill. The skills are from the TiG notes:
	- Jump higher, run faster, push zombies back harder.
	- With all three: +1% ATK (zp50_sp_exp), hits push invulnerable zombies and
	  bosses too, and one of body or endurance can be learned.
	- Body: at 500 HP or more, +5 HP every 3 seconds up to 600, and the HP item gives
	  200 (zp50_item_healthkit). Endurance: the same with AP.
	One point per level, the jump, speed and push strength, and body or endurance
	being a choice are guesses. zp50_sp_exp saves what was learned.

	Must load after zp50_class_human, which sets speed and gravity on every cure.

================================================================================*/

#include <amxmodx>
#include <fakemeta>
#include <fun>
#include <hamsandwich>
#include <cs_maxspeed_api>
#include <zp50_core>

native tig_level_get(id)        // zp50_sp_exp
native tig_skills_get(id)       // same
native tig_skills_set(id, mask) // same
native tig_zombie_stage_get(id) // zp50_zombie_stages, 0 for normal zombies
native tig_zombie_safe(id)      // same
native tig_nemesis_safe(id)     // zp50_nemesis_moves

#define SKILL_JUMP 1
#define SKILL_SPEED 2
#define SKILL_PUSH 4
#define SKILL_BODY 8
#define SKILL_ENDURANCE 16
#define SKILL_BASE (SKILL_JUMP|SKILL_SPEED|SKILL_PUSH)
#define SKILL_COUNT 5

#define JUMP_GRAVITY 0.8        // guess
#define SPEED_MULT 1.1          // guess
#define PUSH_FORCE 40.0         // guess: units per second for each bullet
#define PUSH_RANGE 500.0        // same as zp_knockback_distance
#define REGEN_FROM 500          // TiG notes
#define REGEN_TO 600            // TiG notes
#define REGEN_AMOUNT 5          // TiG notes
#define REGEN_EVERY 3.0         // TiG notes

new const g_name[SKILL_COUNT][] = { "跳躍上升", "速度提升", "擊退喪屍", "專體", "專耐" }

public plugin_init()
{
	register_plugin("[ZP] Human Skills", "1.0", "TIG")

	register_clcmd("say /skill", "cmd_skill")
	RegisterHam(Ham_TraceAttack, "player", "fw_TraceAttack_Post", 1)
	set_task(REGEN_EVERY, "regen", _, _, _, "b")
}

public plugin_natives() register_native("tig_skill_has", "native_has")
public native_has(plugin, params) return has(get_param(1), get_param(2))

bool:has(id, skill) return (tig_skills_get(id) & skill) == skill

points_left(id)
{
	new left = tig_level_get(id), mask = tig_skills_get(id)
	for (new i = 0; i < SKILL_COUNT; i++)
		left -= (mask >> i) & 1
	return left
}

bool:can_learn(id, skill)
{
	if (has(id, skill) || points_left(id) < 1)
		return false

	return skill & SKILL_BASE || (has(id, SKILL_BASE) && !(tig_skills_get(id) & (SKILL_BODY|SKILL_ENDURANCE)))
}

public cmd_skill(id)
{
	new text[64]
	formatex(text, charsmax(text), "\y技能^n\w技能點數: %d", max(points_left(id), 0))
	new menu = menu_create(text, "skill_pick")
	new check = menu_makecallback("skill_check")
	for (new i = 0; i < SKILL_COUNT; i++)
	{
		formatex(text, charsmax(text), "%s%s", g_name[i], has(id, 1 << i) ? " (已學)" : "")
		menu_additem(menu, text, _, _, check)
	}
	menu_display(id, menu)
	return PLUGIN_HANDLED
}

public skill_check(id, menu, item) return can_learn(id, 1 << item) ? ITEM_ENABLED : ITEM_DISABLED

public skill_pick(id, menu, item)
{
	menu_destroy(menu)
	if (0 <= item < SKILL_COUNT && can_learn(id, 1 << item)) // the menu may be old by now
	{
		tig_skills_set(id, tig_skills_get(id) | (1 << item))
		if (is_user_alive(id) && !zp_core_is_zombie(id))
			apply(id)
		cmd_skill(id)
	}
	return PLUGIN_HANDLED
}

public zp_fw_core_cure_post(id, attacker) apply(id)

// Every human class has normal speed and gravity, so these are plain values
apply(id)
{
	if (has(id, SKILL_JUMP))
		set_user_gravity(id, JUMP_GRAVITY)
	if (has(id, SKILL_SPEED))
		cs_set_player_maxspeed_auto(id, SPEED_MULT)
}

public regen()
{
	new players[32], num, id
	get_players(players, num, "ah")
	for (new i = 0; i < num; i++)
	{
		id = players[i]
		if (zp_core_is_zombie(id))
			continue

		new hp = get_user_health(id), ap = get_user_armor(id)
		if (has(id, SKILL_BODY) && REGEN_FROM <= hp < REGEN_TO)
			set_user_health(id, min(hp + REGEN_AMOUNT, REGEN_TO))
		if (has(id, SKILL_ENDURANCE) && REGEN_FROM <= ap < REGEN_TO)
			set_user_armor(id, min(ap + REGEN_AMOUNT, REGEN_TO))
	}
}

public fw_TraceAttack_Post(victim, attacker, Float:damage, Float:direction[3], tracehandle, damage_type)
{
	if (victim == attacker || !(damage_type & DMG_BULLET) || !is_user_alive(attacker) || !is_user_alive(victim))
		return HAM_IGNORED
	if (zp_core_is_zombie(attacker) || !zp_core_is_zombie(victim) || !has(attacker, SKILL_PUSH))
		return HAM_IGNORED
	if ((tig_zombie_stage_get(victim) || tig_zombie_safe(victim) || tig_nemesis_safe(victim)) && !has(attacker, SKILL_BASE))
		return HAM_IGNORED

	new Float:from[3], Float:to[3], Float:velocity[3]
	pev(attacker, pev_origin, from)
	pev(victim, pev_origin, to)
	if (get_distance_f(from, to) > PUSH_RANGE)
		return HAM_IGNORED

	pev(victim, pev_velocity, velocity)
	velocity[0] += direction[0] * PUSH_FORCE
	velocity[1] += direction[1] * PUSH_FORCE
	set_pev(victim, pev_velocity, velocity)
	return HAM_IGNORED
}
