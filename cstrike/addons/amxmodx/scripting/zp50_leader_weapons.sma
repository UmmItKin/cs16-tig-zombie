/*================================================================================

	---------------------------------------------
	-*- [ZP] Leader & Supporter Weapons -*-
	---------------------------------------------

	Leon, Claire, Ada and the Immune Leader spawn with an AK-47 and a Desert Eagle
	with 7 rounds and no spare ones (trailer). A Desert Eagle hit one-shots every zombie except the first zombie and Nemesis, as the owner
	asked for.
	Leon's ATK is +30% while Ada is within 1 metre. Leon starts with 500 AP,
	Claire with 600 AP, and both get fire, frost and flare grenades (TODO.md). The
	loadouts of Ada and the Immune Leader are guesses.
	A Supporter keeps the pistol and gets an M4A1 (the owner). None of them sees ZP's
	weapon menus: the Dockerfile makes those ask tig_has_loadout.
	The Desert Eagle looks like a revolver (trailer). Claire and Ada have the CSO
	female hands (TODO.md).

================================================================================*/

#include <amxmodx>
#include <cstrike>
#include <engine>
#include <fun>
#include <hamsandwich>
#include <cs_weap_models_api>
#include <zp50_core>
#include <zp50_class_human>
#include <zp50_class_nemesis>

native tig_special_get(id) // zp50_special_zombies: 1 = Morpheus, 2 = Combiner

#define RE2_RANGE 39.37     // 1 metre in game units
#define RE2_ATK_MULT 1.3    // TODO: ATK +30%
#define LEON_AP 500         // TODO
#define CLAIRE_AP 600       // TODO
#define IMMUNE_AP 400       // guess: the trailer's leader has 343 to 408

#define LOADOUT_DELAY 0.2    // ZP's buy menu hands out weapons 0.1s after the cure

new const MODEL_REVOLVER_MALE[] = "models/zombie_plague/TIG_MODEL/v_revolver_m.mdl"
new const MODEL_REVOLVER_FEMALE[] = "models/zombie_plague/TIG_MODEL/v_revolver_f.mdl"
new const MODEL_REVOLVER_P[] = "models/zombie_plague/TIG_MODEL/p_revolver.mdl"

new const g_female_weapon[] = { CSW_AK47, CSW_KNIFE, CSW_HEGRENADE, CSW_FLASHBANG, CSW_SMOKEGRENADE }
new const g_female_model[][] = {
	"models/zombie_plague/TIG_MODEL/v_f_ak47.mdl",
	"models/zombie_plague/TIG_MODEL/v_f_knife.mdl",
	"models/zombie_plague/TIG_MODEL/v_f_hegrenade.mdl",
	"models/zombie_plague/TIG_MODEL/v_f_flashbang.mdl",
	"models/zombie_plague/TIG_MODEL/v_f_smokegrenade.mdl"
}

new g_hclass_leon, g_hclass_claire, g_hclass_ada, g_hclass_immune, g_hclass_supporter
new bool:g_was_leader[33]
new g_pistol_menu

public plugin_precache()
{
	precache_model(MODEL_REVOLVER_MALE)
	precache_model(MODEL_REVOLVER_FEMALE)
	precache_model(MODEL_REVOLVER_P)
	for (new i = 0; i < sizeof g_female_model; i++)
		precache_model(g_female_model[i])
}

public plugin_init()
{
	register_plugin("[ZP] Leader Weapons", "1.0", "TIG")

	RegisterHam(Ham_TakeDamage, "player", "fw_TakeDamage_Pre")
	g_pistol_menu = register_menuid("Buy Menu Secondary") // zp50_buy_menus
}

public plugin_natives()
{
	register_native("tig_atk_infinite", "native_atk_infinite")
	register_native("tig_is_leader", "native_is_leader")
	register_native("tig_has_loadout", "native_has_loadout")
}

public native_is_leader(plugin, params)
{
	new id = get_param(1)
	return is_user_alive(id) && !zp_core_is_zombie(id) && is_leader(id)
}

public native_has_loadout(plugin, params)
{
	new id = get_param(1)
	return is_user_alive(id) && !zp_core_is_zombie(id) && (is_leader(id) || is_supporter(id))
}

// Trailer: the HUD shows infinite ATK while a leader holds the Desert Eagle
public native_atk_infinite(plugin, params)
{
	new id = get_param(1)
	return is_user_alive(id) && !zp_core_is_zombie(id) && is_leader(id) && get_user_weapon(id) == CSW_DEAGLE
}

// Classes are registered in plugin_precache of the class plugins, so look them up here
public plugin_cfg()
{
	g_hclass_leon = zp_class_human_get_id("RPD Leon Kennedy")
	g_hclass_claire = zp_class_human_get_id("Claire Redfield")
	g_hclass_ada = zp_class_human_get_id("Ada Wong")
	g_hclass_immune = zp_class_human_get_id("免疫者 Leader")
	g_hclass_supporter = zp_class_human_get_id("特種部隊 Supporter")
}

bool:is_leader(id)
{
	new classid = zp_class_human_get_current(id)
	return classid == g_hclass_leon || classid == g_hclass_claire || classid == g_hclass_ada || classid == g_hclass_immune
}

bool:is_supporter(id) return zp_class_human_get_current(id) == g_hclass_supporter

// Ada is alive and within 1 metre of the player
bool:ada_is_near(id)
{
	new players[32], num
	get_players(players, num, "a")

	for (new i = 0; i < num; i++)
	{
		if (zp_core_is_zombie(players[i]) || zp_class_human_get_current(players[i]) != g_hclass_ada)
			continue

		if (entity_range(id, players[i]) <= RE2_RANGE)
			return true
	}

	return false
}

// Cure, not spawn: ZP applies the human class after its spawn forward
public zp_fw_core_cure_post(id, attacker)
{
	// Leader AP must not carry over when the player survives into the next round
	if (g_was_leader[id])
	{
		set_user_armor(id, 0)
		// ZP sets the knife and grenade models itself on every cure
		cs_reset_player_view_model(id, CSW_DEAGLE)
		cs_reset_player_weap_model(id, CSW_DEAGLE)
		cs_reset_player_view_model(id, CSW_AK47)
	}
	g_was_leader[id] = false

	remove_task(id)
	set_task(LOADOUT_DELAY, "give_loadout", id)
}

public give_loadout(id)
{
	if (!is_user_alive(id) || zp_core_is_zombie(id))
		return

	if (!is_leader(id) && !is_supporter(id))
		return

	// Still open from the countdown, but its keys do nothing for them now
	new menu, keys
	get_user_menu(id, menu, keys)
	if (menu == g_pistol_menu)
		show_menu(id, 0, "^n", 1)

	if (is_supporter(id))
	{
		// Same as below: a pistol already picked would leave the USP on the floor
		strip_user_weapons(id)
		give_item(id, "weapon_knife")
		give_item(id, "weapon_usp")
		give_item(id, "weapon_m4a1")
		cs_set_user_bpammo(id, CSW_USP, 100)
		cs_set_user_bpammo(id, CSW_M4A1, 90)
		return
	}

	g_was_leader[id] = true

	new classid = zp_class_human_get_current(id)
	new bool:female = classid == g_hclass_claire || classid == g_hclass_ada
	cs_set_player_view_model(id, CSW_DEAGLE, female ? MODEL_REVOLVER_FEMALE : MODEL_REVOLVER_MALE)
	cs_set_player_weap_model(id, CSW_DEAGLE, MODEL_REVOLVER_P)
	for (new i = 0; female && i < sizeof g_female_weapon; i++)
		cs_set_player_view_model(id, g_female_weapon[i], g_female_model[i])

	// A full weapon slot would leave the new gun on the floor
	strip_user_weapons(id)
	give_item(id, "weapon_knife")
	give_item(id, "weapon_deagle")
	give_item(id, "weapon_ak47")
	cs_set_user_bpammo(id, CSW_DEAGLE, 0)
	cs_set_user_bpammo(id, CSW_AK47, 90)

	if (classid == g_hclass_ada)
		return

	if (classid == g_hclass_immune)
	{
		set_user_armor(id, IMMUNE_AP)
		return
	}

	set_user_armor(id, classid == g_hclass_leon ? LEON_AP : CLAIRE_AP)
	give_item(id, "weapon_hegrenade")    // ZP fire
	give_item(id, "weapon_flashbang")    // ZP frost
	give_item(id, "weapon_smokegrenade") // ZP flare, the "flash" one
}

public fw_TakeDamage_Pre(victim, inflictor, attacker, Float:damage, damage_type)
{
	if (!is_user_alive(attacker) || attacker == victim)
		return HAM_IGNORED

	if (zp_core_is_zombie(attacker) || !zp_core_is_zombie(victim))
		return HAM_IGNORED

	// Leon: ATK +30% while Ada is near
	if (zp_class_human_get_current(attacker) == g_hclass_leon && ada_is_near(attacker))
		SetHamParamFloat(4, damage * RE2_ATK_MULT)

	// Desert Eagle one-shots normal zombies. Bullets only: a grenade is its own inflictor.
	if (inflictor == attacker && is_leader(attacker) && get_user_weapon(attacker) == CSW_DEAGLE
		&& !zp_core_is_first_zombie(victim) && !zp_class_nemesis_get(victim) && !(1 <= tig_special_get(victim) <= 2))
	{
		// ponytail: damage set to 9999 instead of reading zombie HP. Still kills after ZP zombie defense (0.75): 9999 x 0.75 is far above any zombie HP.
		SetHamParamFloat(4, 9999.0)
	}

	return HAM_HANDLED
}
