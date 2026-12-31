/*================================================================================

	----------------------------------
	-*- [ZP] Other Servers (chat) -*-
	----------------------------------

	Every QUERY_INTERVAL seconds one server from configs/zp50_server_list.ini is
	asked for its map and player count, and the answer goes to chat, as in the
	reference trailer. An empty list keeps the plugin idle.

================================================================================*/

#include <amxmodx>
#include <amxmisc>
#include <sockets>

#define QUERY_INTERVAL 60.0 // trailer: about 60 s apart
#define REPLY_WAIT 1.0
#define MAX_SERVERS 16

new g_name[MAX_SERVERS][64], g_host[MAX_SERVERS][64], g_port[MAX_SERVERS]
new g_count, g_current = -1
new g_socket, bool:g_challenged

public plugin_init()
{
	register_plugin("[ZP] Other Servers", "1.0", "TIG")

	new path[128], line[160], port[8]
	get_configsdir(path, charsmax(path))
	add(path, charsmax(path), "/zp50_server_list.ini")

	new file = fopen(path, "rt")
	if (!file)
		return

	while (g_count < MAX_SERVERS && fgets(file, line, charsmax(line)))
	{
		trim(line)
		if (!line[0] || line[0] == ';')
			continue

		if (parse(line, g_name[g_count], charsmax(g_name[]), g_host[g_count], charsmax(g_host[]), port, charsmax(port)) == 3
			&& 0 < (g_port[g_count] = str_to_num(port)) < 65536)
			g_count++
		else
			log_amx("[TIG] Bad line in zp50_server_list.ini: %s", line)
	}
	fclose(file)

	if (g_count)
		set_task(QUERY_INTERVAL, "query_next", _, _, _, "b")
}

public plugin_end() close_socket()

close_socket()
{
	if (g_socket > 0)
		socket_close(g_socket)
	g_socket = 0
}

public query_next()
{
	close_socket()
	g_current = (g_current + 1) % g_count
	g_challenged = false

	new error
	g_socket = socket_open(g_host[g_current], g_port[g_current], SOCKET_UDP, error)
	if (g_socket <= 0 || error)
	{
		g_socket = 0
		return
	}

	new none[1]
	send_query(none, 0)
}

// A2S_INFO. The server may answer with a 4 byte challenge that has to be sent back.
send_query(const challenge[], len)
{
	new packet[32] = { 0xFF, 0xFF, 0xFF, 0xFF }
	copy(packet[4], charsmax(packet) - 4, "TSource Engine Query")
	for (new i = 0; i < len; i++)
		packet[25 + i] = challenge[i]

	socket_send2(g_socket, packet, 25 + len)
	set_task(REPLY_WAIT, "read_reply")
}

public read_reply()
{
	static data[1024]
	if (g_socket <= 0)
		return

	if (!socket_is_readable(g_socket, 0))
	{
		close_socket()
		return
	}

	new len = socket_recv(g_socket, data, sizeof data)

	if (len >= 9 && data[4] == 'A' && !g_challenged)
	{
		g_challenged = true
		send_query(data[5], 4)
		return
	}

	close_socket()

	new skip[64], map[32], pos
	if (len > 6 && data[4] == 'I')
	{
		pos = 6
		read_string(data, len, pos, skip, charsmax(skip)) // server name
	}
	else if (len > 6 && data[4] == 'm') // old GoldSrc answer
	{
		pos = 5
		read_string(data, len, pos, skip, charsmax(skip)) // address
		read_string(data, len, pos, skip, charsmax(skip)) // server name
	}
	else
		return

	read_string(data, len, pos, map, charsmax(map))
	read_string(data, len, pos, skip, charsmax(skip)) // folder
	read_string(data, len, pos, skip, charsmax(skip)) // game
	if (data[4] == 'I')
		pos += 2 // app id
	if (pos + 1 >= len)
		return

	client_print_color(0, print_team_default, "^4[其他伺服實況] %s | %s:%d", g_name[g_current], g_host[g_current], g_port[g_current])
	client_print_color(0, print_team_default, "^4[其他伺服實況] 地圖: %s | 玩家: %d / %d", map, data[pos] & 0xFF, data[pos + 1] & 0xFF)
	server_print("[TIG] %s | %s | %d/%d", g_name[g_current], map, data[pos] & 0xFF, data[pos + 1] & 0xFF)
}

// Copies one zero-terminated string and moves pos past it. Remote text: control characters are dropped.
read_string(const data[], len, &pos, out[], maxlen)
{
	new n
	while (pos < len && data[pos])
	{
		if (n < maxlen && (data[pos] & 0xFF) >= 32)
			out[n++] = data[pos]
		pos++
	}
	out[n] = 0
	pos++
}
