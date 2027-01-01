/*================================================================================

	--------------------------------------
	-*- [ZP] Hunter: Leap & Wall Climb -*-
	--------------------------------------

	Hunter zombie. Ctrl + jump leaps to where it looks, and again as soon as it has
	landed, like in Left 4 Dead 2 (the owner). Sounds and speed are from DJHD's
	"Hunter L4D2" class. Wall climb (TODO.md) is a vertical speed while jump is held
	next to a wall, its numbers are guesses.

================================================================================*/

#include <amxmodx>
#include <fakemeta>
#include <fakemeta_util>
#include <zp50_core>
#include <zp50_class_zombie>
#include <zp50_class_nemesis>
#include <zp50_grenade_frost>

#define HUNTER_LEAP_SPEED 890
#define HUNTER_LEAP_LIFT 270.0    // a normal jump. Below 180 it would slide over the ground
#define BOT_LEAP_COOLDOWN 1.0
#define HUNTER_CLIMB_SPEED 250.0  // guess
#define HUNTER_WALL_RANGE 32.0    // guess

new const g_sound_leap[][] = {
	"zombie_plague/TIG_SOUND/hunter_jump1.wav",
	"zombie_plague/TIG_SOUND/hunter_jump2.wav",
	"zombie_plague/TIG_SOUND/hunter_jump3.wav"
}

new g_zclass_hunter
new Float:g_bot_next_leap[33]

public plugin_precache()
{
	for (new i = 0; i < sizeof g_sound_leap; i++)
		precache_sound(g_sound_leap[i])
}

public plugin_init()
{
	register_plugin("[ZP] Hunter: Leap & Wall Climb", "1.0", "TIG")

	register_forward(FM_PlayerPreThink, "fw_PreThink")
}

// Classes are registered in plugin_precache of the class plugins, so look them up here
public plugin_cfg()
{
	g_zclass_hunter = zp_class_zombie_get_id("Hunter")
}

public client_putinserver(id) g_bot_next_leap[id] = 0.0

public zp_fw_core_infect_post(id, attacker)
{
	if (is_hunter(id))
		client_print_color(id, print_team_default, "^4[遊戲提示] 按 Ctrl + 跳 向準星方向飛撲，落地後可以再撲。靠牆按住跳可以爬牆")
}

// A Nemesis keeps the zombie class its player chose, so the class alone is not enough
bool:is_hunter(id)
{
	return is_user_alive(id) && zp_core_is_zombie(id) && !zp_class_nemesis_get(id) && zp_class_zombie_get_current(id) == g_zclass_hunter
}

// A wall is within HUNTER_WALL_RANGE in front of the player
bool:wall_ahead(id)
{
	new Float:origin[3], Float:dir[3], Float:end[3]

	pev(id, pev_origin, origin)
	velocity_by_aim(id, floatround(HUNTER_WALL_RANGE), dir)
	for (new i = 0; i < 3; i++)
		end[i] = origin[i] + dir[i]

	new tr = create_tr2()
	engfunc(EngFunc_TraceLine, origin, end, IGNORE_MONSTERS, id, tr)

	new Float:fraction
	get_tr2(tr, TR_flFraction, fraction)
	free_tr2(tr)

	return fraction < 1.0
}

bool:wants_leap(id, buttons)
{
	if (!is_user_bot(id))
		return buttons & IN_JUMP && !(pev(id, pev_oldbuttons) & IN_JUMP)

	// Bots do not know the keys: they leap whenever they crouch
	if (get_gametime() < g_bot_next_leap[id])
		return false
	g_bot_next_leap[id] = get_gametime() + BOT_LEAP_COOLDOWN
	return true
}

public fw_PreThink(id)
{
	if (!is_hunter(id) || zp_grenade_frost_get(id))
		return FMRES_IGNORED

	new buttons = pev(id, pev_button), flags = pev(id, pev_flags), Float:vel[3]

	if (flags & FL_ONGROUND && flags & FL_DUCKING && wants_leap(id, buttons))
	{
		velocity_by_aim(id, HUNTER_LEAP_SPEED, vel)
		vel[2] = floatmax(vel[2], HUNTER_LEAP_LIFT)
		set_pev(id, pev_velocity, vel)
		emit_sound(id, CHAN_STREAM, g_sound_leap[random(sizeof g_sound_leap)], 1.0, ATTN_NORM, 0, PITCH_HIGH)
	}
	else if (buttons & IN_JUMP && !(flags & FL_ONGROUND) && wall_ahead(id))
	{
		pev(id, pev_velocity, vel)
		vel[2] = HUNTER_CLIMB_SPEED
		set_pev(id, pev_velocity, vel)
	}

	return FMRES_IGNORED
}
