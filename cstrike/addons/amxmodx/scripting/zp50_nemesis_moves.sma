/*================================================================================

	------------------------------------------------
	-*- [ZP] Nemesis: RPG, Berserk, Hit Sounds -*-
	------------------------------------------------

	N-1 carries an RPG, N-2 fights with claws (TODO.md). Stages come from
	zp50_zombie_stages.
	- E fires the RPG. N-1 starts with one rocket, the rest have to be bought.
	- N-1: left click does the same stab as right click.
	- HP lost turns into AP. At 1000 AP, G (drop) starts the berserk. N-2 takes no
	  damage and no knockback while it lasts (TiG notes).
	- The Combiner (zp50_special_zombies) uses the same berserk for 500 AP.
	- Every claw hit on a player or a wall sounds like a heavy punch. Air has its own sound.
	Bots buy, fire and go berserk on their own.

	Must load after zp50_zombie_sounds: both answer the same knife sound on the
	same channel, and the client keeps the last one.

================================================================================*/

#include <amxmodx>
#include <engine>
#include <fakemeta>
#include <fun>
#include <hamsandwich>
#include <cs_maxspeed_api>
#include <cs_weap_models_api>
#include <cs_player_models_api>
#include <zp50_core>
#include <zp50_class_nemesis>
#include <zp50_items>
#include <zp50_grenade_frost>

#define ROCKET_COST 5             // guess
#define ROCKET_SPEED 1250         // resource pack
#define ROCKET_RADIUS 250.0       // resource pack
#define ROCKET_MIN_DAMAGE 10.0    // resource pack
#define ROCKET_MAX_DAMAGE 550.0   // TiG notes
#define ROCKET_COOLDOWN 15.0      // TiG notes
#define BERSERK_AP 1000           // TODO
#define BERSERK_TIME 7.0          // resource pack
#define BERSERK_SPEED 1.3         // resource pack

#define TASK_BERSERK 100

new const ROCKET_CLASS[] = "tig_rocket"
new const MODEL_ROCKET[] = "models/rpgrocket.mdl"
new const MODEL_N1_HAND[] = "models/zombie_plague/TIG_MODEL/v_nemesis_claw.mdl"
new const MODEL_N1_RPG[] = "models/zombie_plague/TIG_MODEL/p_nemesis_rpg.mdl"
new const MODEL_N2_HAND[] = "models/zombie_plague/TIG_MODEL/v_n2.mdl"

new const BODY_N2[] = "tig_n2"
new const SOUND_DEATH[] = "zombie_plague/TIG_SOUND/nemesisdead.wav"
new const SOUND_EXPLODE[][] = {
	"zombie_plague/TIG_SOUND/explo_medium_09.wav",
	"zombie_plague/TIG_SOUND/explo_medium_10.wav",
	"zombie_plague/TIG_SOUND/explo_medium_14.wav"
}
new const SOUND_FIRE[] = "weapons/rocketfire1.wav"
new const SOUND_BERSERK[] = "zombie_plague/TIG_SOUND/zombie_rampage.wav"
new const SOUND_HIT[] = "zombie_plague/TIG_SOUND/Nemesis_Attack_Body1.wav"
new const SOUND_MISS[][] = { "zombie_plague/TIG_SOUND/claw_miss_1.wav", "zombie_plague/TIG_SOUND/claw_miss_2.wav" }

new g_item_rocket, g_spr_explosion, g_spr_trail, g_msg_fov
new g_stage[33]        // 0 = not Nemesis, 1 = N-1, 2 = N-2
new g_rockets[33]
new Float:g_next_rocket[33]
native tig_zombie_safe(id) // zp50_zombie_stages

new g_ap[33], g_last_hp[33]
new g_cost[33]         // AP one berserk takes, 0 = cannot
new Float:g_speed[33]  // before the berserk
new bool:g_berserk[33]

public plugin_precache()
{
	precache_model(MODEL_ROCKET)
	precache_model(MODEL_N1_HAND)
	precache_model(MODEL_N1_RPG)
	precache_model(MODEL_N2_HAND)
	g_spr_explosion = precache_model("sprites/zerogxplode.spr")
	g_spr_trail = precache_model("sprites/laserbeam.spr")

	precache_model("models/player/tig_n2/tig_n2.mdl")
	precache_model("models/player/tig_n2/tig_n2T.mdl")
	precache_sound(SOUND_DEATH)
	for (new i = 0; i < sizeof SOUND_EXPLODE; i++)
		precache_sound(SOUND_EXPLODE[i])
	precache_sound(SOUND_FIRE)
	precache_sound(SOUND_BERSERK)
	precache_sound(SOUND_HIT)
	for (new i = 0; i < sizeof SOUND_MISS; i++)
		precache_sound(SOUND_MISS[i])
}

public plugin_init()
{
	register_plugin("[ZP] Nemesis: RPG & Berserk", "1.0", "TIG")

	g_item_rocket = zp_items_register("RPG 火箭彈", ROCKET_COST)
	g_msg_fov = get_user_msgid("SetFOV")

	register_clcmd("drop", "cmd_drop")
	register_forward(FM_PlayerPreThink, "fw_PreThink")
	register_forward(FM_EmitSound, "fw_EmitSound")
	register_touch(ROCKET_CLASS, "*", "rocket_touch")
	RegisterHam(Ham_Weapon_PrimaryAttack, "weapon_knife", "fw_KnifePrimary_Pre")
	RegisterHam(Ham_TraceAttack, "player", "fw_Attack_Pre")
	RegisterHam(Ham_TakeDamage, "player", "fw_Attack_Pre")
	RegisterHam(Ham_TakeDamage, "player", "fw_TakeDamage_Post", 1)
	RegisterHam(Ham_Killed, "player", "fw_Killed_Post", 1)
}

public plugin_natives()
{
	register_native("tig_nemesis_ap", "native_ap")
	register_native("tig_berserk_set", "native_berserk_set")
	register_native("tig_nemesis_safe", "native_safe")
	register_native("tig_nemesis_rockets", "native_rockets")
}

public native_ap(plugin, params) return g_ap[get_param(1)]
// tig_berserk_set(id, cost): lets a zombie collect AP and go berserk, until it dies
public native_berserk_set(plugin, params)
{
	new id = get_param(1)
	g_cost[id] = get_param(2)
	g_last_hp[id] = get_user_health(id)
}
public native_safe(plugin, params) return is_safe(get_param(1))
public native_rockets(plugin, params) return g_rockets[get_param(1)]

// Fired by zp50_zombie_stages
public tig_fw_zombie_stage(id, stage)
{
	if (!zp_class_nemesis_get(id))
		return

	if (!g_stage[id])
	{
		g_last_hp[id] = get_user_health(id)
		g_rockets[id] = 1
	}
	g_cost[id] = BERSERK_AP
	g_stage[id] = stage

	cs_set_player_view_model(id, CSW_KNIFE, stage == 1 ? MODEL_N1_HAND : MODEL_N2_HAND)
	cs_set_player_weap_model(id, CSW_KNIFE, stage == 1 ? MODEL_N1_RPG : "")
	if (stage == 2)
		cs_set_player_model(id, BODY_N2)
}

public zp_fw_core_infect(id, attacker) reset_player(id)
public zp_fw_core_cure(id, attacker) reset_player(id)
public client_disconnected(id) reset_player(id)
public fw_Killed_Post(id)
{
	if (g_stage[id])
		emit_sound(id, CHAN_VOICE, SOUND_DEATH, 1.0, ATTN_NORM, 0, PITCH_NORM)
	reset_player(id)
}
public zp_fw_gamemodes_end(mode) remove_entity_name(ROCKET_CLASS)

reset_player(id)
{
	end_berserk(id + TASK_BERSERK)
	remove_task(id + TASK_BERSERK)
	g_stage[id] = 0
	g_rockets[id] = 0
	g_ap[id] = 0
	g_cost[id] = 0
	g_next_rocket[id] = 0.0
}

/* ---------- RPG ---------- */

public zp_fw_items_select_pre(id, itemid, ignorecost)
{
	if (itemid != g_item_rocket)
		return ZP_ITEM_AVAILABLE

	return g_stage[id] == 1 ? ZP_ITEM_AVAILABLE : ZP_ITEM_DONT_SHOW
}

public zp_fw_items_select_post(id, itemid, ignorecost)
{
	if (itemid != g_item_rocket)
		return

	g_rockets[id]++
	client_print(id, print_center, "RPG: %d (E)", g_rockets[id])
}

public fw_PreThink(id)
{
	if (!g_cost[id] || !is_user_alive(id))
		return FMRES_IGNORED

	if (is_user_bot(id))
		bot_think(id)
	else if (g_stage[id] == 1 && (pev(id, pev_button) & IN_USE) && !(pev(id, pev_oldbuttons) & IN_USE))
		fire_rocket(id)

	return FMRES_IGNORED
}

bot_think(id)
{
	new Float:now = get_gametime()
	if (now < g_next_rocket[id])
		return
	g_next_rocket[id] = now + 0.5 // look for a target twice a second

	new target, body, Float:distance = get_user_aiming(id, target, body, 1500)
	if (!is_user_alive(target) || zp_core_is_zombie(target))
		return

	if (g_ap[id] >= g_cost[id])
		start_berserk(id)

	if (g_stage[id] != 1 || distance < ROCKET_RADIUS)
		return

	if (!g_rockets[id])
		zp_items_force_buy(id, g_item_rocket)
	g_next_rocket[id] = 0.0
	if (g_rockets[id])
		fire_rocket(id)
	else
		g_next_rocket[id] = now + 0.5
}

fire_rocket(id)
{
	new Float:now = get_gametime()
	if (now < g_next_rocket[id] || zp_grenade_frost_get(id))
		return

	if (!g_rockets[id])
	{
		client_print(id, print_center, "RPG: 0")
		return
	}

	new ent = create_entity("info_target")
	if (!ent)
		return

	g_rockets[id]--
	g_next_rocket[id] = now + ROCKET_COOLDOWN

	new Float:origin[3], Float:offset[3], Float:vec[3]
	entity_get_vector(id, EV_VEC_origin, origin)
	entity_get_vector(id, EV_VEC_view_ofs, offset)
	for (new i = 0; i < 3; i++)
		origin[i] += offset[i]

	entity_set_string(ent, EV_SZ_classname, ROCKET_CLASS)
	entity_set_model(ent, MODEL_ROCKET)
	entity_set_size(ent, Float:{0.0, 0.0, 0.0}, Float:{0.0, 0.0, 0.0})
	entity_set_edict(ent, EV_ENT_owner, id)
	entity_set_int(ent, EV_INT_movetype, MOVETYPE_FLY)
	entity_set_int(ent, EV_INT_solid, SOLID_BBOX)
	entity_set_origin(ent, origin)
	velocity_by_aim(id, ROCKET_SPEED, vec)
	entity_set_vector(ent, EV_VEC_velocity, vec)
	vector_to_angle(vec, vec)
	entity_set_vector(ent, EV_VEC_angles, vec)

	message_begin(MSG_BROADCAST, SVC_TEMPENTITY)
	write_byte(TE_BEAMFOLLOW)
	write_short(ent)
	write_short(g_spr_trail)
	write_byte(10) // life
	write_byte(5) // width
	write_byte(100)
	write_byte(100)
	write_byte(100)
	write_byte(200) // brightness
	message_end()

	emit_sound(id, CHAN_WEAPON, SOUND_FIRE, 1.0, ATTN_NORM, 0, PITCH_NORM)
	client_print(id, print_center, "RPG: %d", g_rockets[id])
}

public rocket_touch(ent, other)
{
	new Float:origin[3], attacker = entity_get_edict(ent, EV_ENT_owner)
	entity_get_vector(ent, EV_VEC_origin, origin)

	message_begin(MSG_BROADCAST, SVC_TEMPENTITY)
	write_byte(TE_EXPLOSION)
	engfunc(EngFunc_WriteCoord, origin[0])
	engfunc(EngFunc_WriteCoord, origin[1])
	engfunc(EngFunc_WriteCoord, origin[2])
	write_short(g_spr_explosion)
	write_byte(40) // scale
	write_byte(15) // framerate
	write_byte(TE_EXPLFLAG_NOSOUND)
	message_end()
	emit_sound(ent, CHAN_WEAPON, SOUND_EXPLODE[random(sizeof SOUND_EXPLODE)], 1.0, ATTN_NORM, 0, PITCH_NORM)

	if (is_user_connected(attacker))
	{
		// ponytail: walls do not block the blast, same as ZP's own grenades. Trace each victim if that matters.
		for (new victim = 1; victim <= MaxClients; victim++)
		{
			if (!is_user_alive(victim) || zp_core_is_zombie(victim))
				continue

			new Float:distance = entity_range(ent, victim)
			if (victim == other)
				distance = 0.0
			if (distance <= ROCKET_RADIUS)
				ExecuteHamB(Ham_TakeDamage, victim, ent, attacker, floatmax((1.0 - distance / ROCKET_RADIUS) * ROCKET_MAX_DAMAGE, ROCKET_MIN_DAMAGE), DMG_BLAST)
		}
	}

	remove_entity(ent)
}

/* ---------- Berserk ---------- */

// ZP's knockback skips a blocked hit, so this stops both damage and push
public fw_Attack_Pre(victim) return is_safe(victim) ? HAM_SUPERCEDE : HAM_IGNORED

bool:is_safe(id) return g_berserk[id] && g_stage[id] != 1

public fw_TakeDamage_Post(victim, inflictor, attacker, Float:damage, damage_type)
{
	if (!g_cost[victim])
		return HAM_IGNORED

	new hp = get_user_health(victim)
	if (hp < g_last_hp[victim])
		g_ap[victim] = min(g_ap[victim] + g_last_hp[victim] - hp, BERSERK_AP)
	g_last_hp[victim] = hp
	return HAM_IGNORED
}

public cmd_drop(id)
{
	if (!g_cost[id] || !is_user_alive(id))
		return PLUGIN_CONTINUE

	if (g_ap[id] < g_cost[id])
		client_print(id, print_center, "AP: %d / %d", g_ap[id], g_cost[id])
	else
		start_berserk(id)

	return PLUGIN_HANDLED
}

start_berserk(id)
{
	// Evolving is a boost of its own, and g_speed must not remember that speed
	if (g_berserk[id] || tig_zombie_safe(id))
		return

	if (zp_grenade_frost_get(id))
		zp_grenade_frost_set(id, false)

	g_ap[id] -= g_cost[id]
	g_berserk[id] = true
	g_speed[id] = get_user_maxspeed(id)
	cs_set_player_maxspeed_auto(id, g_speed[id] * BERSERK_SPEED)
	set_user_rendering(id, kRenderFxGlowShell, 0, 255, 0, kRenderNormal, 25)
	set_fov(id, 110)
	emit_sound(id, CHAN_VOICE, SOUND_BERSERK, 1.0, ATTN_NORM, 0, PITCH_NORM)
	set_task(BERSERK_TIME, "end_berserk", id + TASK_BERSERK)
}

public end_berserk(taskid)
{
	new id = taskid - TASK_BERSERK
	if (!g_berserk[id])
		return

	g_berserk[id] = false
	if (!is_user_connected(id))
		return

	cs_set_player_maxspeed_auto(id, g_speed[id])
	if (g_stage[id])
		set_user_rendering(id, kRenderFxGlowShell, 255, 0, 0, kRenderNormal, 25)
	else
		set_user_rendering(id)
	set_fov(id, 90)
}

// Freezing would save the green glow and put it back after the berserk
public zp_fw_grenade_frost_pre(id)
{
	return g_berserk[id] ? PLUGIN_HANDLED : PLUGIN_CONTINUE
}

set_fov(id, fov)
{
	message_begin(MSG_ONE, g_msg_fov, _, id)
	write_byte(fov)
	message_end()
}

/* ---------- Claws ---------- */

public fw_KnifePrimary_Pre(ent)
{
	new id = pev(ent, pev_owner)
	if (!is_user_alive(id) || g_stage[id] != 1)
		return HAM_IGNORED

	ExecuteHamB(Ham_Weapon_SecondaryAttack, ent)
	return HAM_SUPERCEDE
}

public fw_EmitSound(id, channel, const sample[], Float:volume, Float:attn, flags, pitch)
{
	if (!(1 <= id <= MaxClients) || !g_stage[id] || !equal(sample, "weapons/knife_", 14))
		return FMRES_IGNORED

	if (equal(sample[14], "slash", 5))
		emit_sound(id, channel, SOUND_MISS[random(sizeof SOUND_MISS)], volume, attn, flags, pitch)
	else if (equal(sample[14], "hit", 3) || equal(sample[14], "stab", 4))
		emit_sound(id, channel, SOUND_HIT, volume, attn, flags, pitch)
	else // knife_deploy
		return FMRES_IGNORED

	return FMRES_SUPERCEDE
}
