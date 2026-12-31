/*================================================================================

	-------------------------------------------------
	-*- [ZP] Human: Knife Knockback, Fall & Reload -*-
	-------------------------------------------------

	A fall that hurts plays a pain sound, leaders have their own male or female one
	for every hit, Claire and Ada scream in their own voice when infected, reloading
	calls out "Reloading!", and the knife's right click
	knocks back the zombie in front and gives 1 SP. Distance and push strength are
	guesses.

================================================================================*/

#include <amxmodx>
#include <fakemeta>
#include <fakemeta_util>
#include <hamsandwich>
#include <zp50_core>
#include <zp50_class_human>
#include <zp50_ammopacks>

native tig_is_leader(id)        // zp50_leader_weapons
native tig_zombie_stage_get(id) // zp50_zombie_stages

#define DMG_FALL_BIT (1<<5)      // engine DMG_FALL
#define KNIFE_RANGE 64.0         // guess
#define KNIFE_KNOCKBACK 400.0    // guess

#define RELOAD_VOICE_GAP 5.0     // guess: a shotgun reloads shell by shell, call out once
#define PAIN_GAP 1.0             // guess: seconds between two hurt sounds of a leader

const m_fInReload = 54
const m_fInSpecialReload = 55
const LINUX_WEAPON_DIFF = 4
const NO_RELOAD = (1<<2)|(1<<CSW_HEGRENADE)|(1<<CSW_SMOKEGRENADE)|(1<<CSW_C4)|(1<<CSW_FLASHBANG)|(1<<CSW_KNIFE)

// Files from the old TiG collection
new const sound_fall[] = "player/pl_fallpain3.wav"
new const g_pain_male[][] = {
	"zombie_plague/TIG_SOUND/pain_m1.wav",
	"zombie_plague/TIG_SOUND/pain_m2.wav",
	"zombie_plague/TIG_SOUND/pain_m3.wav"
}
new const g_pain_female[][] = {
	"zombie_plague/TIG_SOUND/pain_f1.wav",
	"zombie_plague/TIG_SOUND/pain_f2.wav",
	"zombie_plague/TIG_SOUND/pain_f3.wav"
}
new const g_reload_male[][] = {
	"zombie_plague/TIG_SOUND/reloading_m1.wav",
	"zombie_plague/TIG_SOUND/reloading_m2.wav",
	"zombie_plague/TIG_SOUND/reloading_m3.wav",
	"zombie_plague/TIG_SOUND/reloading_m4.wav"
}
new const g_infect_female[][] = {
	"zombie_plague/TIG_SOUND/FLeader_Infect1.wav",
	"zombie_plague/TIG_SOUND/FLeader_Infect2.wav"
}
new const g_reload_female[][] = {
	"zombie_plague/TIG_SOUND/reloading_f1.wav",
	"zombie_plague/TIG_SOUND/reloading_f2.wav",
	"zombie_plague/TIG_SOUND/reloading_f3.wav"
}

new Float:g_next_reload[33], Float:g_next_pain[33]

public plugin_precache()
{
	new i
	precache_sound(sound_fall)
	for (i = 0; i < sizeof g_pain_male; i++) precache_sound(g_pain_male[i])
	for (i = 0; i < sizeof g_pain_female; i++) precache_sound(g_pain_female[i])
	for (i = 0; i < sizeof g_infect_female; i++) precache_sound(g_infect_female[i])
	for (i = 0; i < sizeof g_reload_male; i++) precache_sound(g_reload_male[i])
	for (i = 0; i < sizeof g_reload_female; i++) precache_sound(g_reload_female[i])
}

public plugin_init()
{
	register_plugin("[ZP] Human: Knife, Fall & Reload", "1.0", "TIG")

	RegisterHam(Ham_TakeDamage, "player", "fw_TakeDamage_Post", 1)
	RegisterHam(Ham_Weapon_SecondaryAttack, "weapon_knife", "fw_KnifeSecondary_Post", 1)

	new weapon[32]
	for (new i = 1; i <= CSW_P90; i++)
	{
		if (!(NO_RELOAD & (1<<i)) && get_weaponname(i, weapon, charsmax(weapon)))
			RegisterHam(Ham_Weapon_Reload, weapon, "fw_Reload_Post", 1)
	}
}

public client_putinserver(id)
{
	g_next_reload[id] = 0.0
	g_next_pain[id] = 0.0
}

bool:is_class(id, const name[])
{
	return zp_class_human_get_current(id) == zp_class_human_get_id(name)
}

bool:is_female(id)
{
	return is_class(id, "Claire Redfield") || is_class(id, "Ada Wong")
}

// Loads after zp50_effects_infect: same channel, so this replaces the scream everyone else has
public zp_fw_core_infect_post(id, attacker)
{
	if (is_user_connected(attacker) && is_female(id))
		emit_sound(id, CHAN_VOICE, g_infect_female[random(sizeof g_infect_female)], 1.0, ATTN_NORM, 0, PITCH_NORM)
}

public fw_Reload_Post(ent)
{
	new id = pev(ent, pev_owner)
	if (!is_user_alive(id) || zp_core_is_zombie(id) || get_gametime() < g_next_reload[id])
		return HAM_IGNORED

	// A full magazine or no spare ammo starts no reload
	if (!get_pdata_int(ent, m_fInReload, LINUX_WEAPON_DIFF) && !get_pdata_int(ent, m_fInSpecialReload, LINUX_WEAPON_DIFF))
		return HAM_IGNORED

	g_next_reload[id] = get_gametime() + RELOAD_VOICE_GAP
	if (is_female(id))
		emit_sound(id, CHAN_VOICE, g_reload_female[random(sizeof g_reload_female)], 1.0, ATTN_IDLE, 0, PITCH_NORM)
	else
		emit_sound(id, CHAN_VOICE, g_reload_male[random(sizeof g_reload_male)], 1.0, ATTN_IDLE, 0, PITCH_NORM)
	return HAM_IGNORED
}

// Any fall that hurts, and every hit on a leader
public fw_TakeDamage_Post(victim, inflictor, attacker, Float:damage, damage_type)
{
	if (damage <= 0.0 || !is_user_alive(victim) || zp_core_is_zombie(victim))
		return HAM_IGNORED

	if (!tig_is_leader(victim))
	{
		if (damage_type & DMG_FALL_BIT)
			emit_sound(victim, CHAN_VOICE, sound_fall, 1.0, ATTN_NORM, 0, PITCH_NORM)
		return HAM_IGNORED
	}

	if (get_gametime() < g_next_pain[victim])
		return HAM_IGNORED

	g_next_pain[victim] = get_gametime() + PAIN_GAP
	if (is_female(victim))
		emit_sound(victim, CHAN_VOICE, g_pain_female[random(sizeof g_pain_female)], 1.0, ATTN_NORM, 0, PITCH_NORM)
	else
		emit_sound(victim, CHAN_VOICE, g_pain_male[random(sizeof g_pain_male)], 1.0, ATTN_NORM, 0, PITCH_NORM)
	return HAM_IGNORED
}

// Right click with a knife: the normal stab, then knock back the zombie in front
public fw_KnifeSecondary_Post(ent)
{
	new id = pev(ent, pev_owner)
	if (!is_user_alive(id) || zp_core_is_zombie(id))
		return HAM_IGNORED

	new Float:origin[3], Float:end[3], Float:dir[3]

	pev(id, pev_origin, origin)
	origin[2] += 16.0 // roughly eye height
	velocity_by_aim(id, floatround(KNIFE_RANGE), dir)
	for (new i = 0; i < 3; i++)
		end[i] = origin[i] + dir[i]

	new tr = create_tr2()
	// As wide as the knife itself: a thin line slips past slim zombie models
	engfunc(EngFunc_TraceHull, origin, end, DONT_IGNORE_MONSTERS, HULL_HEAD, id, tr)

	new hit = get_tr2(tr, TR_pHit)
	free_tr2(tr)

	if (is_user_alive(hit) && zp_core_is_zombie(hit))
	{
		velocity_by_aim(id, floatround(KNIFE_KNOCKBACK), dir)
		set_pev(hit, pev_velocity, dir)
		if (!tig_zombie_stage_get(hit)) // TiG notes: +1 SP, not for bosses
			zp_ammopacks_set(id, zp_ammopacks_get(id) + 1)
	}

	return HAM_IGNORED
}
