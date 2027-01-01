/*================================================================================

	------------------------------------------
	-*- [ZP] Class: Human Leaders & Supporter -*-
	------------------------------------------

	Human classes: Leon 600 HP and Claire 500 HP (TODO.md), Ada (500 HP, guess),
	plus the "Immune Leader" (450 HP, shown in the trailer) and the "Special
	Forces Supporter" (350 HP, guess). Pistols, grenade ammo and armor defaults
	are not set here. Leon and Claire have their own body, the others look like
	normal players. No class can be
	picked from a menu: zp50_round_leader hands them out.

================================================================================*/

#include <amxmodx>
#include <zp50_class_human>

// Tuning. Trailer shows 450 on an Immune Leader; the rest are guesses except Leon and Claire.
#define LEON_HEALTH 600
#define CLAIRE_HEALTH 500
#define ADA_HEALTH 500
#define IMMUNE_HEALTH 450
#define SUPPORTER_HEALTH 350
#define LEADER_SPEED 1.0
#define LEADER_GRAVITY 1.0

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
	new leon = zp_class_human_register(leon_name, leon_info, LEON_HEALTH, LEADER_SPEED, LEADER_GRAVITY)
	zp_class_human_register_model(leon, "Leader_Leon")
	new claire = zp_class_human_register(claire_name, claire_info, CLAIRE_HEALTH, LEADER_SPEED, LEADER_GRAVITY)
	zp_class_human_register_model(claire, "Leader_Claire")
	zp_class_human_register(ada_name, ada_info, ADA_HEALTH, LEADER_SPEED, LEADER_GRAVITY)
	zp_class_human_register(immune_name, immune_info, IMMUNE_HEALTH, LEADER_SPEED, LEADER_GRAVITY)
	zp_class_human_register(supporter_name, supporter_info, SUPPORTER_HEALTH, LEADER_SPEED, LEADER_GRAVITY)
}

// Nobody picks a human class: zp50_round_leader hands them out at random every round
public zp_fw_class_human_select_pre(id, classid)
{
	return ZP_CLASS_DONT_SHOW
}
