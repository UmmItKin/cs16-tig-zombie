#include <amxmodx>
#include <fun>
#include <zp50_items>
#include <zp50_class_human>
#include <screenfade_util>

#define ITEM_NAME "HP 100"
#define ITEM_COST 5

#define ITEM_NAME2 "HP 300"
#define ITEM_COST2 10

new g_ItemID[2];

new const SOUND_MEDKIT[] = "items/smallmedkit1.wav";

public plugin_precache()
{
	precache_sound(SOUND_MEDKIT);
}

public plugin_init()
{
	register_plugin("[ZP] Item: Health Kit", ZP_VERSION_STRING, "colg");

	g_ItemID[0] = zp_items_register(ITEM_NAME, ITEM_COST);
	g_ItemID[1] = zp_items_register(ITEM_NAME2, ITEM_COST2);
}

public zp_fw_items_select_pre(id, itemid, ignorecost)
{
	if (itemid != g_ItemID[0] && itemid != g_ItemID[1])
		return ZP_ITEM_AVAILABLE;
	
	if (zp_core_is_zombie(id))
		return ZP_ITEM_DONT_SHOW;
	
	return ZP_ITEM_AVAILABLE;
}

public zp_fw_items_select_post(id, itemid, ignorecost)
{
	if (itemid != g_ItemID[0] && itemid != g_ItemID[1])
		return;
		
	emit_sound(id, CHAN_ITEM, SOUND_MEDKIT, VOL_NORM, ATTN_NORM, 0, PITCH_NORM);
	new health = get_user_health(id);
	set_user_health(id, max(health, min(health + (itemid == g_ItemID[0] ? 100 : 300), zp_class_human_get_max_health(id, zp_class_human_get_current(id)))));
	UTIL_ScreenFade(id, {0, 0, 255}, 0.6, 0.1, 170);
}