/*================================================================================

	----------------------------------
	-*- [ZP] Colored Map Lights -*-
	----------------------------------

	The reference trailer is played on very dark maps with large red, purple,
	blue and yellow areas. This puts up to four such lights around the map, at
	spawn points and bomb sites that are far apart. Where TIG really had them is
	not known; the darkness itself is zp_lighting in zombieplague.cfg.

================================================================================*/

#include <amxmodx>
#include <engine>

#define LIGHT_RADIUS 90       // guess: in units of 10
#define LIGHT_DISTANCE 1200.0 // guess: least space between two lights
#define LIGHT_REFRESH 5.0     // also how long a joining player may wait for them

// A small map only has room for the first one, which then colors all of it: purple, as in the toxic house of the trailer
new const g_color[][3] = { {90, 20, 110}, {20, 20, 130}, {110, 100, 0}, {160, 0, 0} }
new const g_place[][] = { "info_player_start", "info_player_deathmatch", "func_bomb_target", "info_bomb_target", "hostage_entity", "armoury_entity" }

new Float:g_origin[sizeof g_color][3], g_count

public plugin_init()
{
	register_plugin("[ZP] Colored Map Lights", "1.0", "TIG")

	for (new i = 0; i < sizeof g_place; i++)
	{
		new ent = -1
		while (g_count < sizeof g_color && (ent = find_ent_by_class(ent, g_place[i])))
			add_light(ent)
	}

	if (g_count)
		set_task(LIGHT_REFRESH, "show_lights", _, _, _, "b")
}

add_light(ent)
{
	new Float:origin[3]
	get_brush_entity_origin(ent, origin)
	for (new i = 0; i < g_count; i++)
	{
		if (get_distance_f(origin, g_origin[i]) < LIGHT_DISTANCE)
			return
	}
	g_origin[g_count++] = origin
}

public show_lights()
{
	for (new i = 0; i < g_count; i++)
	{
		message_begin(MSG_BROADCAST, SVC_TEMPENTITY)
		write_byte(TE_DLIGHT)
		write_coord(floatround(g_origin[i][0]))
		write_coord(floatround(g_origin[i][1]))
		write_coord(floatround(g_origin[i][2]) + 64)
		write_byte(LIGHT_RADIUS)
		write_byte(g_color[i][0])
		write_byte(g_color[i][1])
		write_byte(g_color[i][2])
		write_byte(floatround(LIGHT_REFRESH * 10.0) + 2) // life
		write_byte(0) // decay
		message_end()
	}
}
