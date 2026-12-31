/*================================================================================

	-------------------------------------
	-*- [ZP] Server Tips (chat) -*-
	-------------------------------------

	The rotating chat tips from the reference trailer, word for word.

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

	set_task(TIP_INTERVAL, "show_tip", 0, "", 0, "b")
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
