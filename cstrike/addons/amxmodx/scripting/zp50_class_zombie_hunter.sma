/*================================================================================

	---------------------------------
	-*- [ZP] Class: Hunter -*-
	---------------------------------

	Hunter zombie from TODO.md: 400 HP. Jumping and wall climbing are in
	zp50_hunter_moves.

================================================================================*/

#include <amxmodx>
#include <zp50_class_zombie>

#define HUNTER_HEALTH 400
#define HUNTER_SPEED 1.0
#define HUNTER_GRAVITY 1.0

new const zclass_name[] = "Hunter"
new const zclass_info[] = "400 HP, jumps and climbs"

new g_zclass_hunter

public plugin_init()
{
	register_plugin("[ZP] Class: Hunter", "1.0", "TIG")
}

public plugin_precache()
{
	g_zclass_hunter = zp_class_zombie_register(zclass_name, zclass_info, HUNTER_HEALTH, HUNTER_SPEED, HUNTER_GRAVITY)
	zp_class_zombie_register_model(g_zclass_hunter, "tig_test_hunter")
	zp_class_zombie_register_claw(g_zclass_hunter, "models/zombie_plague/TIG_MODEL/v_hunter_claw.mdl")
}
