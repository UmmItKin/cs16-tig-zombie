/*================================================================================

	----------------------------------------------------
	-*- [ZP] Class: Infected, Horde, Scarer, Hunter -*-
	----------------------------------------------------

	The four TiG zombies. Names, bodies and claw colors come from the owner's TiG
	notes: Infected is the Half-Life 2 fast zombie, Horde the one with a headcrab,
	Scarer the one without, Hunter the Left 4 Dead one. The first three have
	yellow hands. Hunter's numbers come from DJHD's "Hunter L4D2" class, its
	leap and climbing are in zp50_hunter_moves.

================================================================================*/

#include <amxmodx>
#include <zp50_class_zombie>

#define YELLOW_CLAW "models/zombie_plague/TIG_MODEL/v_zombie_claw.mdl"

enum _:ZClass { NAME[32], INFO[64], MODEL[32], CLAW[64], HP, Float:SPEED, Float:GRAVITY, Float:KNOCKBACK }

// HP: 400 and 800 are from TODO.md. The owner's 2021 remake shows a Scarer with 1200 HP,
// read here as the first zombie's double HP. Speed and knockback are guesses.
new const g_classes[][ZClass] = {
	{ "Infected", "速度快",         "tig_infected",    YELLOW_CLAW, 400, 1.4,   1.0, 1.0 },
	{ "Horde",    "血量多",         "tig_horde",       YELLOW_CLAW, 800, 0.65,  1.0, 0.5 },
	{ "Scarer",   "抗擊退",         "zombie_source",   YELLOW_CLAW, 600, 0.75,  1.0, 0.25 },
	{ "Hunter",   "Ctrl+E 飛撲, 會爬牆", "tig_test_hunter", "models/zombie_plague/TIG_MODEL/v_hunter_claw.mdl", 710, 290.0, 0.6, 1.0 }
}

public plugin_init()
{
	register_plugin("[ZP] Class: TIG Zombies", "1.0", "TIG")
}

public plugin_precache()
{
	for (new i = 0, class; i < sizeof g_classes; i++)
	{
		class = zp_class_zombie_register(g_classes[i][NAME], g_classes[i][INFO], g_classes[i][HP], g_classes[i][SPEED], g_classes[i][GRAVITY])
		zp_class_zombie_register_kb(class, g_classes[i][KNOCKBACK])
		zp_class_zombie_register_model(class, g_classes[i][MODEL])
		zp_class_zombie_register_claw(class, g_classes[i][CLAW])
	}
}
