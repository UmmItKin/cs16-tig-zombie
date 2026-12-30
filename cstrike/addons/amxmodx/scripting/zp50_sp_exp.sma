/*================================================================================

	-----------------------------------------
	-*- [ZP] SP, EXP, Level and Shop -*-
	-----------------------------------------

	Humans earn SP (ability points) from damage dealt to zombies, and EXP and
	levels from zombie kills, as shown in the reference trailer. SP buys ATK
	(/upgrade), a timed strong potion (/potion) and 999 AP (/armor), or all of
	them from the /shop menu. Progress is saved in data/vault/tig_sp.vault.
	Items marked guess are guesses, see TODO.md.

================================================================================*/

#include <amxmodx>
#include <fun>
#include <hamsandwich>
#include <nvault>
#include <zp50_core>

native tig_poison_cure(id) // zp50_gvirus_monster

// Values from the trailer. Lines marked guess are not in the trailer.
#define SP_DAMAGE 300.0      // trailer
#define SP_DAMAGE_VIP 280.0  // trailer
#define ARMOR_TARGET 999     // trailer: "back to 999 AP"
#define POTION_TIME 3600     // trailer: "1 hour"
#define EXP_PER_KILL 32      // guess: one trailer kill showed +32
#define EXP_CURVE 16.25      // guess: cap = 16.25 * level^2, fits trailer levels 44, 51, 148
#define UPGRADE_COST 1       // guess
#define UPGRADE_ATK 1        // guess: +1% ATK per upgrade
#define POTION_COST 20       // guess
#define POTION_MULT 1.5      // guess
#define ARMOR_COST 50        // guess

new Float:g_damage[33]
new g_sp[33]
new g_exp[33]
new g_level[33]
new g_atk[33]
new g_potion_until[33]
new g_victim_hp
new g_vault, g_key[33][48]

new cvar_vip_flag
new g_hud_popup, g_hud_status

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
	register_clcmd("say /armor", "cmd_armor")

	cvar_vip_flag = register_cvar("zp_sp_vip_flag", "t") // guess: VIP flag, set it to your server's flag

	g_vault = nvault_open("tig_sp")
	g_hud_popup = CreateHudSyncObj()
	g_hud_status = CreateHudSyncObj()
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

	new data[64], time, part[5][12]
	if (!nvault_lookup(g_vault, g_key[id], data, charsmax(data), time))
		return

	parse(data, part[0], 11, part[1], 11, part[2], 11, part[3], 11, part[4], 11)
	g_sp[id] = str_to_num(part[0])
	g_exp[id] = str_to_num(part[1])
	g_level[id] = max(str_to_num(part[2]), 1)
	g_atk[id] = str_to_num(part[3])
	g_potion_until[id] = str_to_num(part[4])
}

public client_disconnected(id)
{
	if (g_key[id][0])
	{
		new data[64]
		formatex(data, charsmax(data), "%d %d %d %d %d", g_sp[id], g_exp[id], g_level[id], g_atk[id], g_potion_until[id])
		nvault_set(g_vault, g_key[id], data)
		g_key[id][0] = 0
	}
	reset_player(id)
}

reset_player(id)
{
	g_damage[id] = 0.0
	g_sp[id] = 0
	g_exp[id] = 0
	g_level[id] = 1
	g_atk[id] = 0
	g_potion_until[id] = 0
}

bool:is_vip(id)
{
	new flag[8]
	get_pcvar_string(cvar_vip_flag, flag, charsmax(flag))
	return (get_user_flags(id) & read_flags(flag)) != 0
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

	new Float:mult = (100.0 + float(g_atk[attacker] * UPGRADE_ATK)) / 100.0
	if (g_potion_until[attacker] > get_systime())
		mult *= POTION_MULT

	SetHamParamFloat(4, damage * mult)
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
		g_sp[attacker]++
		gained++
	}

	if (gained)
	{
		set_hudmessage(255, 255, 0, -1.0, 0.40, 0, 0.0, 1.5, 0.1, 0.1)
		ShowSyncHudMsg(attacker, g_hud_popup, "Get SP")
		show_status(attacker)
	}

	return HAM_IGNORED
}

public fw_Killed_Pre(victim, attacker, shouldgib)
{
	if (!is_human_hits_zombie(attacker, victim))
		return HAM_IGNORED

	add_exp(attacker, EXP_PER_KILL)

	set_hudmessage(255, 255, 0, -1.0, 0.45, 0, 0.0, 1.5, 0.1, 0.1)
	ShowSyncHudMsg(attacker, g_hud_popup, "+%d EXP", EXP_PER_KILL)
	show_status(attacker)

	return HAM_IGNORED
}

// EXP needed to finish a level. Progress resets on each level-up.
exp_cap(level)
{
	return floatround(EXP_CURVE * float(level) * float(level))
}

add_exp(id, amount)
{
	g_exp[id] += amount

	while (g_exp[id] >= exp_cap(g_level[id]))
	{
		g_exp[id] -= exp_cap(g_level[id])
		g_level[id]++

		set_hudmessage(255, 255, 0, -1.0, 0.35, 0, 0.0, 2.0, 0.1, 0.1)
		ShowSyncHudMsg(id, g_hud_popup, "LEVEL UP: %d", g_level[id])
	}
}

show_status(id)
{
	set_hudmessage(255, 255, 0, 0.60, 0.88, 0, 0.0, 3.0, 0.0, 0.0)
	ShowSyncHudMsg(id, g_hud_status, "HP: %d | SP: %d | ATK: %d%%^nLevel: %d | EXP: %d/%d", get_user_health(id), g_sp[id], 100 + g_atk[id] * UPGRADE_ATK, g_level[id], g_exp[id], exp_cap(g_level[id]))
}

// Trailer format: [商城] name 購買了 item
shop_announce(id, const item[])
{
	new name[32]
	get_user_name(id, name, charsmax(name))
	client_print(0, print_chat, "[商城] %s 購買了 %s", name, item)
}

public cmd_shop(id)
{
	new text[96], left = max(g_potion_until[id] - get_systime(), 0)
	formatex(text, charsmax(text), "\y[商城]\w SP: %d", g_sp[id])
	new menu = menu_create(text, "shop_pick")

	formatex(text, charsmax(text), "ATK +%d%% \y%d SP", UPGRADE_ATK, UPGRADE_COST)
	menu_additem(menu, text)
	formatex(text, charsmax(text), "強力聚水 (1小時) \y%d SP", POTION_COST)
	if (left)
		format(text, charsmax(text), "%s \r剩餘 %d 分鐘", text, (left + 59) / 60)
	menu_additem(menu, text)
	formatex(text, charsmax(text), "重回 %d AP 並解除中毒 \y%d SP", ARMOR_TARGET, ARMOR_COST)
	menu_additem(menu, text)

	menu_display(id, menu)
	return PLUGIN_HANDLED
}

public shop_pick(id, menu, item)
{
	menu_destroy(menu)
	switch (item)
	{
		case 0: cmd_upgrade(id)
		case 1: cmd_potion(id)
		case 2: cmd_armor(id)
	}
	return PLUGIN_HANDLED
}

public cmd_vip(id)
{
	// Trailer's SP rule, in its own words
	client_print(id, print_chat, "[系統提示] 造成 %d 點傷害能獲得 1 SP (VIP 只需造成 %d 點傷害)", floatround(SP_DAMAGE), floatround(SP_DAMAGE_VIP))
	return PLUGIN_HANDLED
}

public cmd_upgrade(id)
{
	if (g_sp[id] < UPGRADE_COST)
	{
		client_print(id, print_chat, "[TIG] /upgrade costs %d SP.", UPGRADE_COST)
		return PLUGIN_HANDLED
	}

	g_sp[id] -= UPGRADE_COST
	g_atk[id]++
	show_status(id)
	return PLUGIN_HANDLED
}

public cmd_potion(id)
{
	if (g_sp[id] < POTION_COST)
	{
		client_print(id, print_chat, "[TIG] /potion costs %d SP.", POTION_COST)
		return PLUGIN_HANDLED
	}

	g_sp[id] -= POTION_COST
	g_potion_until[id] = max(g_potion_until[id], get_systime()) + POTION_TIME
	shop_announce(id, "強力聚水 (1小時)")
	show_status(id)
	return PLUGIN_HANDLED
}

public cmd_armor(id)
{
	if (!is_user_alive(id) || zp_core_is_zombie(id))
		return PLUGIN_HANDLED

	if (g_sp[id] < ARMOR_COST)
	{
		client_print(id, print_chat, "[TIG] /armor costs %d SP.", ARMOR_COST)
		return PLUGIN_HANDLED
	}

	g_sp[id] -= ARMOR_COST
	set_user_armor(id, ARMOR_TARGET)
	tig_poison_cure(id)
	shop_announce(id, "重回 999 AP 並解除中毒")
	show_status(id)
	return PLUGIN_HANDLED
}
