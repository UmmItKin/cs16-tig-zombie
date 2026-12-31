/*================================================================================

	--------------------------------------------------------
	-*- [ZP] G-Virus Monster: Models, Hurt Sound, Grenade -*-
	--------------------------------------------------------

	Every G stage gets its own hand and body model (TODO.md). Stages come from
	zp50_zombie_stages. A G-virus grenade comes with every stage and every 25
	seconds (TiG notes). It drains AP and gives the deadly poison (zp50_poison).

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
#include <zp50_core>
#include <zp50_class_nemesis>
#include <zp50_class_zombie>

native tig_poison_add(id, attacker, deadly) // zp50_poison

#define HP_PER_PLAYER 650         // trailer: 16250 HP with 25 players. Refilled at every stage.
#define GRENADE_RADIUS 240.0      // same as ZP's infection bomb
#define GRENADE_AP_DRAIN 100      // guess
#define GRENADE_EVERY 25.0        // TiG notes

#define TASK_GRENADE 300

const PEV_NADE_TYPE = pev_flTimeStepSound // ZP's custom grenade field
const NADE_TYPE_GVIRUS = 5555

// William Birkin, one body and hand per stage, as in the trailer
new const g_body[][] = { "tig_g1", "tig_g2", "tig_g3" }
new const g_hand[][] = {
	"models/zombie_plague/TIG_MODEL/v_g1.mdl",
	"models/zombie_plague/TIG_MODEL/v_g2.mdl",
	"models/zombie_plague/TIG_MODEL/v_g3.mdl"
}
new const g_pain[][] = {
	"zombie_plague/TIG_SOUND/tyrant_pain01.wav",
	"zombie_plague/TIG_SOUND/tyrant_pain02.wav"
}
new const g_death[][] = {
	"zombie_plague/TIG_SOUND/zombi_death_1.wav",
	"zombie_plague/TIG_SOUND/zombi_death_2.wav"
}
new const SOUND_EXPLODE[] = "zombie_plague/TIG_SOUND/zombie_bomb_exp.wav"

new g_spr_explosion
new g_stage[33] // 0 = not the G-Virus Monster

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
	for (i = 0; i < sizeof g_death; i++)
		precache_sound(g_death[i])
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

public plugin_natives() register_native("tig_gmonster_make", "native_make")

// tig_gmonster_make(id, players): the G modes and the admin menu use it
public native_make(plugin, params)
{
	new id = get_param(1)

	// The player's own zombie class choice is restored for later rounds
	new own = zp_class_zombie_get_next(id)
	zp_class_zombie_set_next(id, zp_class_zombie_get_id("G-Virus Monster"))
	zp_core_infect(id, id)
	zp_class_zombie_set_next(id, own == ZP_INVALID_ZOMBIE_CLASS ? 0 : own)
	set_user_health(id, max(get_user_health(id), HP_PER_PLAYER * get_param(2)))
}

// Fired by zp50_zombie_stages
public tig_fw_zombie_stage(id, stage)
{
	if (zp_class_nemesis_get(id))
		return

	g_stage[id] = stage
	cs_set_player_model(id, g_body[stage - 1])
	cs_set_player_view_model(id, CSW_KNIFE, g_hand[stage - 1])

	remove_task(id + TASK_GRENADE)
	set_task(GRENADE_EVERY, "give_grenade", id + TASK_GRENADE, _, _, "b")
	give_grenade(id + TASK_GRENADE)
}

public give_grenade(taskid)
{
	new id = taskid - TASK_GRENADE
	if (user_has_weapon(id, CSW_HEGRENADE))
	{
		cs_set_user_bpammo(id, CSW_HEGRENADE, cs_get_user_bpammo(id, CSW_HEGRENADE) + 1)
		return
	}

	give_item(id, "weapon_hegrenade")
	engclient_cmd(id, "weapon_knife") // a new grenade is drawn on its own
}

public zp_fw_core_infect(id, attacker) reset_player(id)
public zp_fw_core_cure(id, attacker) reset_player(id)
public client_disconnected(id) reset_player(id)
public fw_Killed_Post(id)
{
	// Still alive: zp50_zombie_stages turned the kill into the next stage
	if (is_user_alive(id))
		return

	if (g_stage[id])
		emit_sound(id, CHAN_VOICE, g_death[random(sizeof g_death)], 1.0, ATTN_NORM, 0, PITCH_NORM)
	reset_player(id)
}

reset_player(id)
{
	g_stage[id] = 0
	remove_task(id + TASK_GRENADE)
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
		tig_poison_add(victim, pev(ent, pev_owner), true)
	}

	engfunc(EngFunc_RemoveEntity, ent)
}
