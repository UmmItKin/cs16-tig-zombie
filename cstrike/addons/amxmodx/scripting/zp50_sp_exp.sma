/*================================================================================

	-----------------------------------------
	-*- [ZP] SP, EXP, Level and Shop -*-
	-----------------------------------------

	Humans earn SP (ability points) from damage dealt to zombies, and EXP, RP,
	combo and sometimes a herb from zombie kills, as shown in the reference
	trailer. Zombies earn a little SP and EXP per human. SP buys ATK (/upgrade),
	and RP a timed health potion (/potion), also in the /shop menu. SP is ZP's ammo pack count, so the extra items cost SP as well.
	Progress is saved in data/vault/tig_sp.vault, every round and on disconnect.
	Items marked guess are guesses, see TODO.md.

================================================================================*/

#include <amxmodx>
#include <engine>
#include <fun>
#include <hamsandwich>
#include <nvault>
#include <zp50_core>
#include <zp50_class_human>
#include <zp50_class_nemesis>
#include <zp50_class_zombie>
#include <zp50_ammopacks>
#include <zp50_gamemodes>

native tig_atk_infinite(id) // zp50_leader_weapons
native tig_is_leader(id)    // same
native tig_zombie_stage_get(id) // zp50_zombie_stages
native tig_nemesis_ap(id)       // zp50_nemesis_moves
native tig_nemesis_rockets(id)  // same
native tig_special_get(id)      // zp50_special_zombies

// Values from the trailer. Lines marked guess are not in the trailer.
#define SP_DAMAGE 300.0      // trailer
#define SP_DAMAGE_VIP 280.0  // trailer
#define POTION_TIME 3600     // trailer: "1 hour"
#define EXP_KILL_MIN 32      // trailer kills gave 32 to 224, no rule visible: random
#define EXP_KILL_MAX 224
#define RP_PER_KILL 3        // trailer
#define ZOMBIE_SP 1          // trailer: G-3 killing a human
#define ZOMBIE_EXP 8         // trailer: same
#define EVOLVE_SP 5          // trailer: every new G stage takes 5 SP
#define HERB_CHANCE 10       // guess: percent per kill
#define HERB_GOLD_CHANCE 25  // guess: percent of herbs
#define HERB_HP 100          // guess: red herb. Gold: full HP, +100 AP
#define EXP_CURVE 16.25      // guess: cap = 16.25 * level^2, within 2% of trailer levels 44, 51, 148
#define UPGRADE_COST 1       // guess
#define UPGRADE_ATK 1        // guess: +1% ATK per upgrade
#define SKILLS_BASE 7        // zp50_skills: jump, speed and push
#define SKILLS_ATK 1         // owner: knowing all three gives +1% ATK
#define POTION_RP 80         // mall screenshot
#define START_RP 205         // TiG notes
#define POTION_HP 100        // guess: extra HP in every human life
#define COMBO_STEP 5         // screenshot: 15 kills gave morale level 4, so one level per 5 from level 1
#define POOR_ZOMBIE_SP 100   // TiG notes: a killed zombie with less SP than this gets 1 SP
#define POOR_ZOMBIE_LEFT 204 // TiG notes: until 3:24 is left on the clock

#define STATUS_X 0.72 // the client moves a line that would leave the screen back to the left

new const g_combo_sound[][] = {
	"zombie_plague/TIG_SOUND/triplekill.wav",
	"zombie_plague/TIG_SOUND/multikill.wav",
	"zombie_plague/TIG_SOUND/incredible.wav"
}
new const SOUND_LEVEL[] = "zombie_plague/TIG_SOUND/promoted.wav"

new Float:g_damage[33]
new g_exp[33]
new g_rp[33]
new g_combo[33]
new g_level[33]
new g_atk[33]
new g_potion_until[33]
new g_skills[33] // zp50_skills owns the meaning
new Float:g_round_start
new g_victim_hp
new g_vault, g_key[33][48]

new cvar_vip_flag
new g_hud_sp, g_hud_exp, g_hud_status

public plugin_precache()
{
	for (new i = 0; i < sizeof g_combo_sound; i++)
		precache_sound(g_combo_sound[i])
	precache_sound(SOUND_LEVEL)
}

public plugin_natives()
{
	register_native("tig_level_get", "native_level_get")
	register_native("tig_skills_get", "native_skills_get")
	register_native("tig_skills_set", "native_skills_set")
}

public native_level_get(plugin, params) return g_level[get_param(1)]
public native_skills_get(plugin, params) return g_skills[get_param(1)]
public native_skills_set(plugin, params) g_skills[get_param(1)] = get_param(2)

public plugin_init()
{
	register_plugin("[ZP] SP, EXP, Level and Shop", "1.0", "TIG")

	RegisterHam(Ham_TakeDamage, "player", "fw_TakeDamage_Pre")
	RegisterHam(Ham_TakeDamage, "player", "fw_TakeDamage_Post", 1)
	// Pre hook, so the victim is still a zombie when the kill is counted
	RegisterHam(Ham_Killed, "player", "fw_Killed_Pre")

	register_clcmd("say /vip", "cmd_vip")
	register_clcmd("say /shop", "cmd_shop")
	register_clcmd("say /upgrade", "cmd_upgrade")
	register_clcmd("say /potion", "cmd_potion")

	cvar_vip_flag = register_cvar("zp_sp_vip_flag", "t") // guess: VIP flag, set it to your server's flag

	g_vault = nvault_open("tig_sp")
	register_event("HLTV", "save_all", "a", "1=0", "2=0") // every round start
	g_hud_sp = CreateHudSyncObj()
	g_hud_exp = CreateHudSyncObj()
	g_hud_status = CreateHudSyncObj()
	set_task(1.0, "show_all_status", _, _, _, "b")
}

public plugin_end()
{
	nvault_close(g_vault)
}

// The 1 hour potion has to outlive a map change, so everything is saved on disconnect
public client_putinserver(id)
{
	reset_player(id)
	g_key[id][0] = 0
	if (is_user_bot(id) || is_user_hltv(id))
		return

	// ponytail: on a LAN server everybody has the same Steam ID, so the name is the key and can be borrowed. Fine for LAN.
	get_user_authid(id, g_key[id], charsmax(g_key[]))
	if (containi(g_key[id], "_LAN") != -1 || containi(g_key[id], "PENDING") != -1)
	{
		new name[32]
		get_user_name(id, name, charsmax(name))
		formatex(g_key[id], charsmax(g_key[]), "name:%s", name)
	}

	new data[80], time, part[7][12]
	if (!nvault_lookup(g_vault, g_key[id], data, charsmax(data), time))
		return

	parse(data, part[0], 11, part[1], 11, part[2], 11, part[3], 11, part[4], 11, part[5], 11, part[6], 11)
	zp_ammopacks_set(id, str_to_num(part[0]))
	g_exp[id] = str_to_num(part[1])
	g_level[id] = max(str_to_num(part[2]), 1)
	g_atk[id] = str_to_num(part[3])
	g_potion_until[id] = str_to_num(part[4])
	g_rp[id] = str_to_num(part[5])
	g_skills[id] = str_to_num(part[6])
}

public client_disconnected(id)
{
	save_player(id)
	g_key[id][0] = 0
	reset_player(id)
}

save_player(id)
{
	if (!g_key[id][0])
		return

	new data[80]
	formatex(data, charsmax(data), "%d %d %d %d %d %d %d", zp_ammopacks_get(id), g_exp[id], g_level[id], g_atk[id], g_potion_until[id], g_rp[id], g_skills[id])
	nvault_set(g_vault, g_key[id], data)
}

// A killed server never calls client_disconnected. Closing the vault writes it to disk.
public save_all()
{
	g_round_start = get_gametime()
	for (new id = 1; id <= MaxClients; id++)
		save_player(id)

	nvault_close(g_vault)
	g_vault = nvault_open("tig_sp")
}

reset_player(id)
{
	g_damage[id] = 0.0
	g_exp[id] = 0
	g_rp[id] = START_RP
	g_combo[id] = 0
	g_level[id] = 1
	g_atk[id] = 0
	g_potion_until[id] = 0
	g_skills[id] = 0
}

bool:is_vip(id)
{
	new flag[8]
	get_pcvar_string(cvar_vip_flag, flag, charsmax(flag))
	return (get_user_flags(id) & read_flags(flag)) != 0
}

atk_percent(id, base) return base + g_atk[id] * UPGRADE_ATK + ((g_skills[id] & SKILLS_BASE) == SKILLS_BASE ? SKILLS_ATK : 0)

// An old TiG screenshot shows 68% with an MP5, so ATK depends on the gun. The two numbers are the owner's.
gun_atk(id)
{
	switch (get_user_weapon(id))
	{
		case CSW_AK47: return 200
		case CSW_M4A1: return 150
	}
	return 100
}

// Humans attacking zombies only
bool:is_human_hits_zombie(attacker, victim)
{
	return is_user_connected(attacker) && attacker != victim && !zp_core_is_zombie(attacker) && zp_core_is_zombie(victim)
}

public fw_TakeDamage_Pre(victim, inflictor, attacker, Float:damage, damage_type)
{
	if (!is_human_hits_zombie(attacker, victim))
		return HAM_IGNORED

	g_victim_hp = get_user_health(victim)

	// A grenade is its own inflictor, so the gun in hand does not count for it
	SetHamParamFloat(4, damage * float(atk_percent(attacker, inflictor == attacker ? gun_atk(attacker) : 100)) / 100.0)
	return HAM_HANDLED
}

public fw_TakeDamage_Post(victim, inflictor, attacker, Float:damage, damage_type)
{
	if (!is_human_hits_zombie(attacker, victim))
		return HAM_IGNORED

	// HP really lost, so a 9999 one-shot does not pay out 9999 damage
	new dealt = g_victim_hp - max(get_user_health(victim), 0)
	if (dealt <= 0)
		return HAM_IGNORED

	new Float:per_sp = is_vip(attacker) ? SP_DAMAGE_VIP : SP_DAMAGE
	g_damage[attacker] += float(dealt)

	new gained
	while (g_damage[attacker] >= per_sp)
	{
		g_damage[attacker] -= per_sp
		gained++
	}

	if (gained)
	{
		add_sp(attacker, gained)
		set_hudmessage(255, 180, 0, -1.0, 0.36, 0, 0.0, 1.5, 0.1, 0.5)
		ShowSyncHudMsg(attacker, g_hud_sp, "Get SP")
		show_status(attacker)
	}

	return HAM_IGNORED
}

public fw_Killed_Pre(victim, attacker, shouldgib)
{
	// Alive again: zp50_zombie_stages turned the kill into the next G stage
	if (get_user_health(victim) > 0)
		return HAM_IGNORED

	g_combo[victim] = 0
	if (is_human_hits_zombie(attacker, victim))
	{
		g_rp[attacker] += RP_PER_KILL
		g_combo[attacker]++
		if (g_combo[attacker] % COMBO_STEP == 0)
			combo_announce(attacker)
		if (zp_ammopacks_get(victim) < POOR_ZOMBIE_SP && round_left() > POOR_ZOMBIE_LEFT)
			add_sp(victim, 1)
		add_exp(attacker, random_num(EXP_KILL_MIN, EXP_KILL_MAX))
		if (random_num(1, 100) <= HERB_CHANCE)
			give_herb(attacker)
	}
	else
		reward_zombie(victim, attacker)

	return HAM_IGNORED
}

round_left() return floatround(get_cvar_float("mp_roundtime") * 60.0 - (get_gametime() - g_round_start))

// Both lines are from an old TiG screenshot
combo_announce(id)
{
	new name[32], step = g_combo[id] / COMBO_STEP
	get_user_name(id, name, charsmax(name))
	client_print_color(0, print_team_red, "^3[Combo] %s 已殺死 %d 隻喪屍!!!! 士氣指數上升 1 點!!!!", name, g_combo[id])
	client_print_color(0, print_team_red, "^4[TiG] %s 的士氣達到 ^3%d ^4等級!!!!", name, step + 1)
	client_cmd(id, "spk ^"%s^"", g_combo_sound[min(step, sizeof g_combo_sound) - 1])
}

public zp_fw_core_infect_post(id, attacker)
{
	g_combo[id] = 0
	reward_zombie(id, attacker)
}

reward_zombie(victim, attacker)
{
	if (attacker == victim || !is_user_connected(attacker) || !zp_core_is_zombie(attacker))
		return

	add_sp(attacker, ZOMBIE_SP)
	add_exp(attacker, ZOMBIE_EXP)
}

// Fired by zp50_zombie_stages
public tig_fw_zombie_stage(id, stage)
{
	if (stage > 1 && !zp_class_nemesis_get(id))
		add_sp(id, -EVOLVE_SP)
}

// Fires after ZP has set the class HP
public zp_fw_core_cure_post(id, attacker)
{
	if (g_potion_until[id] > get_systime())
		set_user_health(id, get_user_health(id) + POTION_HP)
}

give_herb(id)
{
	new bool:gold = random_num(1, 100) <= HERB_GOLD_CHANCE
	new name[32], hp = get_user_health(id), full = zp_class_human_get_max_health(id, zp_class_human_get_current(id))

	set_user_health(id, max(hp, gold ? full : min(hp + HERB_HP, full)))
	if (gold)
		set_user_armor(id, get_user_armor(id) + 100)

	get_user_name(id, name, charsmax(name))
	client_print_color(0, print_team_default, "^3[獎勵] %s 隨機獲得^4%s", name, gold ? "金色草藥" : "紅色草藥")
}

add_sp(id, amount)
{
	zp_ammopacks_set(id, max(zp_ammopacks_get(id) + amount, 0))
}

// EXP needed to finish a level. Progress resets on each level-up.
exp_cap(level)
{
	return max(floatround(EXP_CURVE * float(level) * float(level) / 100.0), 1) * 100
}

add_exp(id, amount)
{
	g_exp[id] += amount
	set_hudmessage(255, 255, 0, -1.0, 0.84, 0, 0.0, 2.0, 0.1, 1.0)
	ShowSyncHudMsg(id, g_hud_exp, "+ %d EXP", amount)

	while (g_exp[id] >= exp_cap(g_level[id]))
	{
		g_exp[id] -= exp_cap(g_level[id])
		g_level[id]++

		ShowSyncHudMsg(id, g_hud_exp, "LEVEL UP: %d", g_level[id])
		client_cmd(id, "spk ^"%s^"", SOUND_LEVEL)
	}
	show_status(id)
}

public show_all_status()
{
	new players[32], num
	get_players(players, num, "ch")
	for (new i = 0; i < num; i++)
		show_status(players[i])
}

// The bottom right HUD. A dead player sees the one of the player they watch.
show_status(viewer)
{
	new id = is_user_alive(viewer) ? viewer : entity_get_int(viewer, EV_INT_iuser2)
	if (!is_user_alive(id))
		return

	// Higher for spectators, who have a black bar there
	new Float:y = id == viewer ? 0.85 : 0.77
	new class[48], extra[48], stage = tig_zombie_stage_get(id)

	// Format and color from the owner's 2021 remake, the bosses have their own color (the owner)
	if (zp_core_is_zombie(id))
	{
		new bool:nemesis = bool:zp_class_nemesis_get(id)
		if (nemesis)
		{
			formatex(class, charsmax(class), "Nemesis N-%d", stage)
			formatex(extra, charsmax(extra), "^nAP: %d/1000 | RPG: %d", tig_nemesis_ap(id), tig_nemesis_rockets(id))
		}
		else
		{
			zp_class_zombie_get_name(zp_class_zombie_get_current(id), class, charsmax(class))
			if (stage)
				format(class, charsmax(class), "%s G-%d", class, stage)
			else if (tig_special_get(id) == 2)
				formatex(extra, charsmax(extra), "^nAP: %d/500", tig_nemesis_ap(id))
		}

		set_hudmessage(255, stage ? 0 : 255, stage && !nemesis ? 255 : 0, STATUS_X, y, 0, 0.0, 1.2, 0.0, 0.0)
		ShowSyncHudMsg(viewer, g_hud_status, "HP: %d | Class: %s | SP: %d^nLevel: %d | Exp: %d/%d | Combo: %d%s", get_user_health(id), class, zp_ammopacks_get(id), g_level[id], g_exp[id], exp_cap(g_level[id]), g_combo[id], extra)
		return
	}

	new atk[16] = "無限"
	if (!tig_atk_infinite(id))
		formatex(atk, charsmax(atk), "%d%%", atk_percent(id, gun_atk(id)))

	// Nobody has a class before the zombies appear.
	// Own line: the game client has room for 80 bytes per line, and a Chinese character takes 3.
	if (zp_gamemodes_get_current() != ZP_NO_GAME_MODE)
	{
		zp_class_human_get_name(zp_class_human_get_current(id), class, charsmax(class))
		format(class, charsmax(class), "Class: %s^n", class)
	}

	// Trailer leader: salmon, "Combo". Normal human in an old screenshot: green, "Combo(E)"
	new bool:leader = bool:tig_is_leader(id)
	if (leader)
		set_hudmessage(255, 120, 110, STATUS_X, y, 1, 0.0, 1.2, 0.0, 0.0)
	else
		set_hudmessage(100, 220, 100, STATUS_X, y, 0, 0.0, 1.2, 0.0, 0.0)
	ShowSyncHudMsg(viewer, g_hud_status, "%sHP: %d | SP: %d | RP: %d | ATK: %s^nLevel: %d | EXP: %d/%d | %s: %d", class, get_user_health(id), zp_ammopacks_get(id), g_rp[id], atk, g_level[id], g_exp[id], exp_cap(g_level[id]), leader ? "Combo" : "Combo(E)", g_combo[id])
}

// Trailer format: [商城] name 購買了 item
shop_announce(id, const item[], const extra[] = "")
{
	new name[32]
	get_user_name(id, name, charsmax(name))
	client_print_color(0, print_team_red, "^4[商城]^1 %s 購買了 ^3%s^1%s", name, item, extra)
}

// Items 1 to 6 are the mall from an old screenshot, paid with RP. ATK costs SP.
// ponytail: nobody remembers what the grey ones do. Give them a price check and an effect once known.
public cmd_shop(id)
{
	new text[96], left = potion_left(id)
	formatex(text, charsmax(text), "\y商城^n\wRP: %d | SP: %d", g_rp[id], zp_ammopacks_get(id))
	new menu = menu_create(text, "shop_pick")
	new off = menu_makecallback("shop_item_off")

	menu_additem(menu, "槍械經驗轉移工具", _, _, off)
	menu_additem(menu, "槍械雙經 | 150 RP 1小時", _, _, off)
	menu_additem(menu, "彈藥改造 | 150 RP 1小時", _, _, off)
	menu_additem(menu, "士氣之證", _, _, off)
	if (left)
	{
		formatex(text, charsmax(text), "體力藥水 | \y尚餘時間: %d分鐘", (left + 59) / 60)
		menu_additem(menu, text, _, _, off)
	}
	else
	{
		formatex(text, charsmax(text), "體力藥水 | \y%d RP 1小時", POTION_RP)
		menu_additem(menu, text)
	}
	menu_additem(menu, "火焰覺醒 | $80 1小時", _, _, off)

	formatex(text, charsmax(text), "ATK +%d%% | \y%d SP", UPGRADE_ATK, UPGRADE_COST)
	menu_additem(menu, text)

	menu_display(id, menu)
	return PLUGIN_HANDLED
}

public shop_item_off(id, menu, item) return ITEM_DISABLED

potion_left(id) return max(g_potion_until[id] - get_systime(), 0)

public shop_pick(id, menu, item)
{
	menu_destroy(menu)
	switch (item)
	{
		case 4: cmd_potion(id)
		case 6: cmd_upgrade(id)
	}
	return PLUGIN_HANDLED
}

public cmd_vip(id)
{
	// Trailer's SP rule, in its own words
	client_print_color(id, print_team_default, "^4[遊戲提示] 造成 %d 點傷害能獲得 1 SP (VIP 只需造成 %d 點傷害)", floatround(SP_DAMAGE), floatround(SP_DAMAGE_VIP))
	return PLUGIN_HANDLED
}

public cmd_upgrade(id)
{
	if (zp_ammopacks_get(id) < UPGRADE_COST)
	{
		client_print(id, print_chat, "[TIG] /upgrade costs %d SP.", UPGRADE_COST)
		return PLUGIN_HANDLED
	}

	add_sp(id, -UPGRADE_COST)
	g_atk[id]++
	show_status(id)
	return PLUGIN_HANDLED
}

public cmd_potion(id)
{
	new left = potion_left(id)
	if (left)
	{
		client_print_color(id, print_team_default, "^4[商城]^1 體力藥水 尚餘時間: %d分鐘", (left + 59) / 60)
		return PLUGIN_HANDLED
	}
	if (g_rp[id] < POTION_RP)
	{
		client_print_color(id, print_team_default, "^4[商城]^1 體力藥水需要 %d RP", POTION_RP)
		return PLUGIN_HANDLED
	}

	g_rp[id] -= POTION_RP
	if (is_user_alive(id) && !zp_core_is_zombie(id))
		set_user_health(id, get_user_health(id) + POTION_HP)
	g_potion_until[id] = get_systime() + POTION_TIME
	shop_announce(id, "體力藥水", " (1小時)")
	show_status(id)
	return PLUGIN_HANDLED
}
