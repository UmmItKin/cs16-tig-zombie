/*================================================================================

	------------------------------------------
	-*- [ZP] Class: Human Leaders & Supporter -*-
	------------------------------------------

	Human classes: Leon 600 HP and Claire 500 HP (TODO.md), Ada (500 HP, guess),
	plus the "Immune Leader" (450 HP, shown in the trailer) and the "Special
	Forces Supporter" (350 HP, guess). Pistols, grenade ammo and armor defaults
	are not set here. Male leaders, female leaders and supporters each have their
	own body. So has an admin who is a Classic Human. No class can be
	picked from a menu: zp50_round_leader hands them out.

================================================================================*/

#include <amxmodx>
#include <cs_player_models_api>
#include <zp50_core>
#include <zp50_class_human>

// Tuning. Trailer shows 450 on an Immune Leader; the rest are guesses except Leon and Claire.
#define LEON_HEALTH 600
#define CLAIRE_HEALTH 500
#define ADA_HEALTH 500
#define IMMUNE_HEALTH 450
#define SUPPORTER_HEALTH 350
#define LEADER_SPEED 1.0
#define LEADER_GRAVITY 1.0

#define MODEL_MALE "Leader_Leon"
#define MODEL_FEMALE "Leader_Claire"
#define MODEL_SUPPORTER "urban" // SEAL Team 6, in every CS 1.6. The Dockerfile takes it from the Classic Human
#define MODEL_ADMIN "Leon_Admin"

new const leon_name[] = "RPD Leon Kennedy"
new const leon_info[] = "600 HP, frost/fire/flash"
new const claire_name[] = "Claire Redfield"
new const claire_info[] = "500 HP, frost/fire/flash"
new const ada_name[] = "Ada Wong"
new const ada_info[] = "500 HP"
new const immune_name[] = "免疫者 Leader"
new const immune_info[] = "450 HP"
new const supporter_name[] = "特種部隊 Supporter"
new const supporter_info[] = "350 HP"

public plugin_init()
{
	register_plugin("[ZP] Class: Human Leaders & Supporter", "1.0", "TIG")
}

public plugin_precache()
{
	add_class(leon_name, leon_info, LEON_HEALTH, MODEL_MALE)
	add_class(claire_name, claire_info, CLAIRE_HEALTH, MODEL_FEMALE)
	add_class(ada_name, ada_info, ADA_HEALTH, MODEL_FEMALE)
	add_class(immune_name, immune_info, IMMUNE_HEALTH, MODEL_MALE)
	add_class(supporter_name, supporter_info, SUPPORTER_HEALTH, MODEL_SUPPORTER)
	precache_model("models/player/Leon_Admin/Leon_Admin.mdl")
}

add_class(const name[], const info[], health, const model[])
{
	zp_class_human_register_model(zp_class_human_register(name, info, health, LEADER_SPEED, LEADER_GRAVITY), model)
}

// Must load after zp50_class_human, which sets the class body in the same forward
public zp_fw_core_cure_post(id, attacker)
{
	if (get_user_flags(id) & ADMIN_BAN && zp_class_human_get_current(id) == zp_class_human_get_id("Classic Human"))
		cs_set_player_model(id, MODEL_ADMIN)
}

// Nobody picks a human class: zp50_round_leader hands them out at random every round
public zp_fw_class_human_select_pre(id, classid)
{
	return ZP_CLASS_DONT_SHOW
}
