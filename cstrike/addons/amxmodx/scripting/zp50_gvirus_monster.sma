/*================================================================================

	--------------------------------------------------------
	-*- [ZP] G-Virus Monster: Models, Hurt Sound, Grenade -*-
	--------------------------------------------------------

	Every G stage gets its own hand and body model and one G-virus grenade
	(TODO.md). Stages come from zp50_zombie_stages. The grenade drains AP and
	poisons humans: HP ticks away with a cough, down to 1 HP. A 999 AP purchase
	(/armor) removes the poison.

	Must load after zp50_item_infection_bomb and zp50_zombie_sounds: this plugin
	overrides their grenade type and pain sound for the G line.

================================================================================*/

#include <amxmodx>
#include <cstrike>
#include <fakemeta>
#include <fun>
#include <hamsandwich>
#include <cs_player_models_api>
#include <cs_weap_models_api>
#include <screenfade_util>
#include <zp50_core>
#include <zp50_class_nemesis>

#define GRENADE_RADIUS 240.0      // same as ZP's infection bomb
#define GRENADE_AP_DRAIN 100      // guess
#define POISON_DAMAGE 3           // guess: HP per second
#define POISON_SECONDS 10         // guess

#define TASK_POISON 200

const PEV_NADE_TYPE = pev_flTimeStepSound // ZP's custom grenade field
const NADE_TYPE_GVIRUS = 5555

// ponytail: stand-ins, no William Birkin model exists in the resource pack. Swap the names when one does.
new const g_body[][] = { "tig_test_spitter", "tig_test_boomer", "tig_test_boomer" }
new const g_hand[][] = {
	"models/zombie_plague/TIG_MODEL/v_spitter_claw.mdl",
	"models/zombie_plague/TIG_MODEL/v_boomer_claw.mdl",
	"models/zombie_plague/TIG_MODEL/v_n2.mdl"
}
new const g_pain[][] = {
	"zombie_plague/TIG_SOUND/hulk_pain_2.wav",
	"zombie_plague/TIG_SOUND/hulk_pain_12.wav",
	"zombie_plague/TIG_SOUND/hulk_pain_13.wav"
}
new const g_cough[][] = {
	"zombie_plague/TIG_SOUND/cough1.wav",
	"zombie_plague/TIG_SOUND/cough2.wav",
	"zombie_plague/TIG_SOUND/cough3.wav"
}
new const SOUND_EXPLODE[] = "zombie_plague/TIG_SOUND/zombie_bomb_exp.wav"

new g_spr_explosion
new g_stage[33] // 0 = not the G-Virus Monster
new g_poison[33] // seconds left

public plugin_precache()
{
	new path[96], i
	for (i = 0; i < sizeof g_body; i++)
	{
		formatex(path, charsmax(path), "models/player/%s/%s.mdl", g_body[i], g_body[i])
		precache_model(path)
		precache_model(g_hand[i])
	}
	for (i = 0; i < sizeof g_pain; i++)
		precache_sound(g_pain[i])
	for (i = 0; i < sizeof g_cough; i++)
		precache_sound(g_cough[i])
	precache_sound(SOUND_EXPLODE)
	g_spr_explosion = precache_model("sprites/zombie_plague/zombiebomb_exp.spr")
}

public plugin_init()
{
	register_plugin("[ZP] G-Virus Monster", "1.0", "TIG")

	register_forward(FM_EmitSound, "fw_EmitSound")
	register_forward(FM_SetModel, "fw_SetModel")
	RegisterHam(Ham_Think, "grenade", "fw_ThinkGrenade")
	RegisterHam(Ham_Killed, "player", "fw_Killed_Post", 1)
}

public plugin_natives()
{
	register_native("tig_poison_cure", "native_poison_cure")
	register_native("tig_poison_get", "native_poison_get")
}

public native_poison_cure(plugin, params) cure_poison(get_param(1))
public native_poison_get(plugin, params) return g_poison[get_param(1)]

// Fired by zp50_zombie_stages
public tig_fw_zombie_stage(id, stage)
{
	if (zp_class_nemesis_get(id))
		return

	g_stage[id] = stage
	cs_set_player_model(id, g_body[stage - 1])
	cs_set_player_view_model(id, CSW_KNIFE, g_hand[stage - 1])
	if (stage == 3)
		set_user_rendering(id, kRenderFxGlowShell, 255, 0, 0, kRenderNormal, 25)

	if (user_has_weapon(id, CSW_HEGRENADE))
		cs_set_user_bpammo(id, CSW_HEGRENADE, cs_get_user_bpammo(id, CSW_HEGRENADE) + 1)
	else
		give_item(id, "weapon_hegrenade")
	engclient_cmd(id, "weapon_knife") // a new grenade is drawn on its own
}

public zp_fw_core_infect(id, attacker) reset_player(id)
public zp_fw_core_cure(id, attacker) reset_player(id)
public client_disconnected(id) reset_player(id)
public fw_Killed_Post(id) reset_player(id)

reset_player(id)
{
	if (g_stage[id] == 3 && is_user_connected(id))
		set_user_rendering(id)
	g_stage[id] = 0
	cure_poison(id)
}

public fw_EmitSound(id, channel, const sample[], Float:volume, Float:attn, flags, pitch)
{
	if (!(1 <= id <= MaxClients) || !g_stage[id] || !equal(sample, "player/bhit", 11))
		return FMRES_IGNORED

	emit_sound(id, channel, g_pain[random(sizeof g_pain)], volume, attn, flags, pitch)
	return FMRES_SUPERCEDE
}

/* ---------- Grenade ---------- */

public fw_SetModel(ent, const model[])
{
	if (!equal(model, "models/w_hegrenade.mdl"))
		return

	// Not thrown yet
	new Float:dmgtime
	pev(ent, pev_dmgtime, dmgtime)
	if (dmgtime == 0.0)
		return

	new owner = pev(ent, pev_owner)
	if (1 <= owner <= MaxClients && g_stage[owner])
		set_pev(ent, PEV_NADE_TYPE, NADE_TYPE_GVIRUS)
}

public fw_ThinkGrenade(ent)
{
	if (!pev_valid(ent) || pev(ent, PEV_NADE_TYPE) != NADE_TYPE_GVIRUS)
		return HAM_IGNORED

	new Float:dmgtime
	pev(ent, pev_dmgtime, dmgtime)
	if (dmgtime > get_gametime())
		return HAM_IGNORED

	explode(ent)
	return HAM_SUPERCEDE
}

explode(ent)
{
	new Float:origin[3], victim = -1
	pev(ent, pev_origin, origin)

	message_begin(MSG_BROADCAST, SVC_TEMPENTITY)
	write_byte(TE_EXPLOSION)
	engfunc(EngFunc_WriteCoord, origin[0])
	engfunc(EngFunc_WriteCoord, origin[1])
	engfunc(EngFunc_WriteCoord, origin[2] + 20.0)
	write_short(g_spr_explosion)
	write_byte(40) // scale
	write_byte(15) // framerate
	write_byte(TE_EXPLFLAG_NOSOUND)
	message_end()
	emit_sound(ent, CHAN_WEAPON, SOUND_EXPLODE, 1.0, ATTN_NORM, 0, PITCH_NORM)

	while ((victim = engfunc(EngFunc_FindEntityInSphere, victim, origin, GRENADE_RADIUS)) != 0)
	{
		if (!is_user_alive(victim) || zp_core_is_zombie(victim))
			continue

		set_user_armor(victim, max(get_user_armor(victim) - GRENADE_AP_DRAIN, 0))
		g_poison[victim] = POISON_SECONDS
		if (!task_exists(victim + TASK_POISON))
			set_task(1.0, "poison_tick", victim + TASK_POISON, _, _, "b")
	}

	engfunc(EngFunc_RemoveEntity, ent)
}

public poison_tick(taskid)
{
	new id = taskid - TASK_POISON
	if (!is_user_alive(id) || zp_core_is_zombie(id))
	{
		cure_poison(id)
		return
	}

	// ponytail: poison never kills, so nobody needs the frag for it
	set_user_health(id, max(get_user_health(id) - POISON_DAMAGE, 1))
	UTIL_ScreenFade(id, {0, 120, 0}, 0.4, 0.1, 90)
	if (g_poison[id] % 4 == 0)
		emit_sound(id, CHAN_VOICE, g_cough[random(sizeof g_cough)], 1.0, ATTN_NORM, 0, PITCH_NORM)

	if (--g_poison[id] <= 0)
		cure_poison(id)
}

cure_poison(id)
{
	g_poison[id] = 0
	remove_task(id + TASK_POISON)
}
