#include <amxmodx>
#include <fun>
#include <zp50_items>
#include <zp50_class_human>
#include <screenfade_util>

native tig_skill_has(id, skill) // zp50_skills

#define ITEM_NAME "HP 120"
#define ITEM_COST 5
#define HP_GAIN 120        // TiG notes
#define HP_GAIN_BODY 200   // TiG notes: with the body skill
#define HP_LIMIT_BODY 600  // TiG notes: the body skill buys while below this
#define HP_LIMIT 200       // guess: an old screenshot shows a normal human with 200 HP
#define SKILL_BODY 8       // zp50_skills

new g_ItemID;

new const SOUND_MEDKIT[] = "items/smallmedkit1.wav";

public plugin_precache()
{
	precache_sound(SOUND_MEDKIT);
}

public plugin_init()
{
	register_plugin("[ZP] Item: Health Kit", ZP_VERSION_STRING, "colg");

	g_ItemID = zp_items_register(ITEM_NAME, ITEM_COST);
}

hp_limit(id)
{
	return max(tig_skill_has(id, SKILL_BODY) ? HP_LIMIT_BODY : HP_LIMIT, zp_class_human_get_max_health(id, zp_class_human_get_current(id)));
}

public zp_fw_items_select_pre(id, itemid, ignorecost)
{
	if (itemid != g_ItemID)
		return ZP_ITEM_AVAILABLE;

	if (zp_core_is_zombie(id))
		return ZP_ITEM_DONT_SHOW;

	return get_user_health(id) < hp_limit(id) ? ZP_ITEM_AVAILABLE : ZP_ITEM_NOT_AVAILABLE;
}

public zp_fw_items_select_post(id, itemid, ignorecost)
{
	if (itemid != g_ItemID)
		return;

	emit_sound(id, CHAN_ITEM, SOUND_MEDKIT, VOL_NORM, ATTN_NORM, 0, PITCH_NORM);
	set_user_health(id, min(get_user_health(id) + (tig_skill_has(id, SKILL_BODY) ? HP_GAIN_BODY : HP_GAIN), hp_limit(id)));
	UTIL_ScreenFade(id, {0, 0, 255}, 0.6, 0.1, 170);
}
