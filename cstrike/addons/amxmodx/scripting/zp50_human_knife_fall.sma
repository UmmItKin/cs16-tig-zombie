/*================================================================================

	-------------------------------------------------
	-*- [ZP] Human: Knife Knockback, Fall & Reload -*-
	-------------------------------------------------

	From TODO.md: a fall that hurts plays a pain sound (male for Leon, female for
	Claire and Ada), reloading calls out "Reloading!", and the knife's right click
	knocks back the zombie in front. Distance, push strength and the sound files
	are guesses.

================================================================================*/

#include <amxmodx>
#include <fakemeta>
#include <fakemeta_util>
#include <hamsandwich>
#include <zp50_core>
#include <zp50_class_human>

#define DMG_FALL_BIT (1<<5)      // engine DMG_FALL
#define KNIFE_RANGE 64.0         // guess
#define KNIFE_KNOCKBACK 400.0    // guess

#define RELOAD_VOICE_GAP 5.0     // guess: a shotgun reloads shell by shell, call out once
#define PITCH_FEMALE 130         // guess

const m_fInReload = 54
const m_fInSpecialReload = 55
const LINUX_WEAPON_DIFF = 4
const NO_RELOAD = (1<<2)|(1<<CSW_HEGRENADE)|(1<<CSW_SMOKEGRENADE)|(1<<CSW_C4)|(1<<CSW_FLASHBANG)|(1<<CSW_KNIFE)

// ponytail: stock CS sounds, and one male grunt pitched up for the women. Swap in TIG files when they exist.
new const sound_fall[] = "player/pl_fallpain3.wav"
new const sound_fall_leader[] = "player/pl_pain5.wav"
// ponytail: synthetic voice, the L4D2 lines are not in the resource pack
new const sound_reload_male[] = "zombie_plague/TIG_SOUND/reloading_m.wav"
new const sound_reload_female[] = "zombie_plague/TIG_SOUND/reloading_f.wav"

new Float:g_next_reload[33]

public plugin_precache()
{
	precache_sound(sound_fall)
	precache_sound(sound_fall_leader)
	precache_sound(sound_reload_male)
	precache_sound(sound_reload_female)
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
}

bool:is_class(id, const name[])
{
	return zp_class_human_get_current(id) == zp_class_human_get_id(name)
}

bool:is_female(id)
{
	return is_class(id, "Claire Redfield") || is_class(id, "Ada Wong")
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
	emit_sound(id, CHAN_VOICE, is_female(id) ? sound_reload_female : sound_reload_male, 1.0, ATTN_IDLE, 0, PITCH_NORM)
	return HAM_IGNORED
}

public fw_TakeDamage_Post(victim, inflictor, attacker, Float:damage, damage_type)
{
	if (damage > 0.0 && (damage_type & DMG_FALL_BIT) && is_user_alive(victim) && !zp_core_is_zombie(victim))
	{
		if (is_female(victim))
			emit_sound(victim, CHAN_VOICE, sound_fall_leader, 1.0, ATTN_NORM, 0, PITCH_FEMALE)
		else
			emit_sound(victim, CHAN_VOICE, is_class(victim, "RPD Leon Kennedy") ? sound_fall_leader : sound_fall, 1.0, ATTN_NORM, 0, PITCH_NORM)
	}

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
	}

	return HAM_IGNORED
}
