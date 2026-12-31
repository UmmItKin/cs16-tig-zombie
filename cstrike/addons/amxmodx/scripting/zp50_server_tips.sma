/*================================================================================

	-------------------------------------
	-*- [ZP] Server Tips (chat) -*-
	-------------------------------------

	The rotating chat tips from the reference trailer, word for word.
	Also loads the Chinese chat lines and keeps bot radio out of the chat.

================================================================================*/

#include <amxmodx>

#define TIP_INTERVAL 75.0 // trailer: about 75 s apart

new const g_tips[][] = {
	"[遊戲提示] 造成 300 點傷害能獲得 1 SP (VIP 只需造成 280 點傷害)",
	"[遊戲提示] AP 能防止被喪屍彈感染！",
	"[遊戲提示] AGH999 能即時解除任何中毒狀態及獲得 999 AP！",
	"[公告] 唔想成日排隊等入 Server？請打 /vip 查看詳情吧！"
}

new g_tip_index

public plugin_init()
{
	register_plugin("[ZP] Server Tips", "1.0", "TIG")

	// Loaded after every ZP plugin, so these lines replace the ZP ones
	register_dictionary("tig.txt")

	register_message(get_user_msgid("TextMsg"), "msg_text")
	register_message(get_user_msgid("SendAudio"), "msg_audio")

	set_task(TIP_INTERVAL, "show_tip", 0, "", 0, "b")
}

// "Fire in the hole!" comes from the game itself, so YaPB cannot turn it off
public msg_text()
{
	if (get_msg_arg_int(1) != print_radio)
		return PLUGIN_CONTINUE

	new sender[4]
	get_msg_arg_string(2, sender, charsmax(sender))
	return is_user_bot(str_to_num(sender)) ? PLUGIN_HANDLED : PLUGIN_CONTINUE
}

public msg_audio()
{
	// Only this one: the round start voices also have a bot as their sender
	new audio[32]
	get_msg_arg_string(2, audio, charsmax(audio))
	return equal(audio, "%!MRAD_FIREINHOLE") && is_user_bot(get_msg_arg_int(1)) ? PLUGIN_HANDLED : PLUGIN_CONTINUE
}

// The client uses sv_downloadurl only once per map and server until the game is closed.
// "httpstop" clears that memory, so files added later are fetched over HTTP too.
public client_putinserver(id)
{
	if (!is_user_bot(id))
		client_cmd(id, "httpstop")
}

public show_tip()
{
	client_print_color(0, print_team_default, "^4%s", g_tips[g_tip_index])
	g_tip_index = (g_tip_index + 1) % sizeof g_tips
}
