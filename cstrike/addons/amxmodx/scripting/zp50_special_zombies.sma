/*================================================================================

	----------------------------------------------------
	-*- [ZP] Special Zombies: Morpheus, Combiner, Boomber -*-
	----------------------------------------------------

	The trailer shows "Morpheus Detected" and "Combiner Detected" in the middle of
	an infection round (0:21). The TiG notes call them M and CB:
	- M: 15000 HP.
	- CB: 15000 HP, cannot buy madness, 500 AP and G for a safe speed boost.
	- Boomber: G blows it up. Appears at random.
	Guesses: the chance, one of each per round, speeds, knockback, and that 15000 HP
	is 600 per player (25 players, like the G-Monster's 16250 at 650). The blast
	drains 100 AP and poisons. Nobody has the models, so normal bodies stand in.

================================================================================*/

#include <amxmodx>
#include <fun>
#include <hamsandwich>
#include <zp50_core>
#include <zp50_items>
#include <zp50_gamemodes>
#include <zp50_class_zombie>
#include <zp50_class_nemesis>

native tig_berserk_set(id, cost)        // zp50_nemesis_moves
native tig_virus_blast(id, attacker, deadly) // zp50_gvirus_monster

#define SPECIAL_CHANCE 10    // guess: percent of the infections and zombie respawns
#define HP_PER_PLAYER 600
#define COMBINER_AP 500      // TiG notes
#define BOT_BLAST_RANGE 120  // guess: a bot blows up this close to a human

#define TASK_BOT 100

enum { NONE, MORPHEUS, COMBINER, BOOMBER }
enum _:Special { NAME[16], MODEL[32], HP, Float:SPEED, Float:KNOCKBACK }

new const g_special[][Special] = {
	{ "", "", 0, 0.0, 0.0 },
	{ "Morpheus", "tig_infected", 15000, 1.2, 0.25 },
	{ "Combiner", "zombie_source", 15000, 1.0, 0.25 },
	{ "Boomber", "tig_horde", 400, 0.9, 1.0 }
}
new const CLAW[] = "models/zombie_plague/TIG_MODEL/v_zombie_claw.mdl"

new g_class[sizeof g_special], bool:g_used[sizeof g_special]
new g_zclass_gvirus, g_mode_multi, g_item_madness, g_hud, g_spr_blast
new g_want[33] = { ZP_INVALID_ZOMBIE_CLASS, ... } // class this infection must give, while it runs
new g_own[33]                                     // the player's own choice meanwhile

public plugin_precache()
{
	for (new i = MORPHEUS; i < sizeof g_special; i++)
	{
		g_class[i] = zp_class_zombie_register(g_special[i][NAME], "", g_special[i][HP], g_special[i][SPEED], 1.0)
		zp_class_zombie_register_kb(g_class[i], g_special[i][KNOCKBACK])
		zp_class_zombie_register_model(g_class[i], g_special[i][MODEL])
		zp_class_zombie_register_claw(g_class[i], CLAW)
	}
	g_spr_blast = precache_model("sprites/zombie_plague/zombiebomb_exp.spr")
}

public plugin_init()
{
	register_plugin("[ZP] Special Zombies", "1.0", "TIG")
	register_clcmd("drop", "cmd_drop")
	g_hud = CreateHudSyncObj()
}

public plugin_cfg()
{
	g_zclass_gvirus = zp_class_zombie_get_id("G-Virus Monster")
	g_mode_multi = zp_gamemodes_get_id("Multiple Infection Mode")
	g_item_madness = zp_items_get_id("Zombie Madness")
}

public plugin_natives() register_native("tig_special_get", "native_get")

// 0 = none, 1 = Morpheus, 2 = Combiner, 3 = Boomber
public native_get(plugin, params) return special_get(get_param(1))

special_get(id)
{
	if (!zp_core_is_zombie(id) || zp_class_nemesis_get(id))
		return NONE

	for (new i = MORPHEUS, class = zp_class_zombie_get_current(id); i < sizeof g_special; i++)
	{
		if (g_class[i] == class)
			return i
	}
	return NONE
}

public zp_fw_gamemodes_start(mode) arrayset(g_used, false, sizeof g_used)

/* ---------- Who becomes one ---------- */

public zp_fw_core_infect(id, attacker)
{
	g_own[id] = zp_class_zombie_get_next(id)
	if (g_own[id] == g_zclass_gvirus || zp_class_nemesis_get(id))
		return

	// The first zombies of a round have no attacker
	new kind = random_num(MORPHEUS, BOOMBER)
	if (attacker && !g_used[kind] && zp_gamemodes_get_current() == g_mode_multi && random(100) < SPECIAL_CHANCE)
	{
		g_used[kind] = true
		g_want[id] = g_class[kind]
		zp_class_zombie_set_next(id, g_want[id])
	}
	else if (is_user_bot(id))
	{
		// ZP gives a bot that rolls a hidden class the next open one, which would nearly always be Infected
		do g_want[id] = random(zp_class_zombie_get_count())
		while (g_want[id] == g_zclass_gvirus || is_hidden(g_want[id]))
	}
}

public zp_fw_class_zombie_select_pre(id, classid)
{
	if (g_want[id] != ZP_INVALID_ZOMBIE_CLASS)
		return classid == g_want[id] ? ZP_CLASS_AVAILABLE : ZP_CLASS_NOT_AVAILABLE

	return is_hidden(classid) ? ZP_CLASS_DONT_SHOW : ZP_CLASS_AVAILABLE
}

bool:is_hidden(classid)
{
	for (new i = MORPHEUS; i < sizeof g_class; i++)
	{
		if (classid == g_class[i])
			return true
	}
	return false
}

public zp_fw_core_infect_post(id, attacker)
{
	remove_task(id + TASK_BOT)
	g_want[id] = ZP_INVALID_ZOMBIE_CLASS

	new kind = special_get(id)
	if (!kind)
		return

	zp_class_zombie_set_next(id, g_own[id] == ZP_INVALID_ZOMBIE_CLASS ? 0 : g_own[id])
	set_hudmessage(255, 60, 50, 0.05, 0.46, 1, 0.0, 6.0, 0.1, 0.5)
	ShowSyncHudMsg(0, g_hud, "%s Detected", g_special[kind][NAME])

	if (kind == BOOMBER)
	{
		if (is_user_bot(id))
			set_task(0.5, "bot_think", id + TASK_BOT, _, _, "b")
		return
	}

	new players[32], num
	get_players(players, num, "a")
	set_user_health(id, HP_PER_PLAYER * num)
	if (kind == COMBINER)
		tig_berserk_set(id, COMBINER_AP)
}

public client_disconnected(id)
{
	remove_task(id + TASK_BOT)
	g_want[id] = ZP_INVALID_ZOMBIE_CLASS
}

public zp_fw_items_select_pre(id, itemid, ignorecost)
{
	return itemid == g_item_madness && special_get(id) == COMBINER ? ZP_ITEM_DONT_SHOW : ZP_ITEM_AVAILABLE
}

/* ---------- Boomber ---------- */

public cmd_drop(id)
{
	if (!is_user_alive(id) || special_get(id) != BOOMBER)
		return PLUGIN_CONTINUE

	blow_up(id)
	return PLUGIN_HANDLED
}

public bot_think(taskid)
{
	new id = taskid - TASK_BOT
	if (!is_user_alive(id) || special_get(id) != BOOMBER)
	{
		remove_task(taskid)
		return
	}

	new origin[3], other[3]
	get_user_origin(id, origin)
	for (new i = 1; i <= MaxClients; i++)
	{
		if (!is_user_alive(i) || zp_core_is_zombie(i))
			continue

		get_user_origin(i, other)
		if (get_distance(origin, other) <= BOT_BLAST_RANGE)
		{
			blow_up(id)
			return
		}
	}
}

blow_up(id)
{
	if (zp_gamemodes_get_current() == ZP_NO_GAME_MODE)
		return

	new origin[3]
	get_user_origin(id, origin)
	message_begin(MSG_PVS, SVC_TEMPENTITY, origin)
	write_byte(TE_EXPLOSION)
	write_coord(origin[0])
	write_coord(origin[1])
	write_coord(origin[2] + 20)
	write_short(g_spr_blast)
	write_byte(40) // scale
	write_byte(15) // framerate
	write_byte(TE_EXPLFLAG_NOSOUND)
	message_end()

	tig_virus_blast(id, id, false)
	ExecuteHamB(Ham_Killed, id, id, 2) // 2 = always gib
}
