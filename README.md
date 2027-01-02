<div align="center">

# CS16 TIG Zombie

復刻 **[TiGservers.com] CS 1.6 #11 喪屍場**（ZM|biohazard）

![Counter-Strike 1.6](https://img.shields.io/badge/Counter--Strike-1.6-24292f?style=flat-square&logo=counterstrike&logoColor=white)
![AMX Mod X 1.9](https://img.shields.io/badge/AMX_Mod_X-1.9-24292f?style=flat-square)
![Zombie Plague 5.0](https://img.shields.io/badge/Zombie_Plague-5.0-24292f?style=flat-square)
![Pawn](https://img.shields.io/badge/Pawn-24292f?style=flat-square)
![YaPB 4.4](https://img.shields.io/badge/YaPB-4.4-24292f?style=flat-square)
![Docker](https://img.shields.io/badge/Docker-24292f?style=flat-square&logo=docker&logoColor=white)
![nginx](https://img.shields.io/badge/nginx-24292f?style=flat-square&logo=nginx&logoColor=white)

[參考影片](https://www.youtube.com/watch?v=Rtwg6HNA-qw) · [功能和進度](./TODO.md)

</div>

## 開始

需要 Docker 和 Docker Compose。

```shell
git clone https://github.com/ToInfinityGaming/cs16-tig-zombie.git
cd cs16-tig-zombie
cp -v .env.example .env
```

打開 `.env` 修改：

| 設定 | 內容 |
|---|---|
| `HOST_IP` | 只在這台電腦玩就不用改；給區域網路的人玩，填這台電腦的區域網路 IP |
| `ADMIN_NAME` | 你的遊戲名稱，用這個名稱進場的人就是管理員；留空就沒有管理員 |

```shell
docker compose up -d
```

第一次會從 Steam 下載伺服器，要等一會。然後在遊戲主控台輸入 `connect 127.0.0.1:27015`，或換成你的 `HOST_IP`。

> [!WARNING]
> 管理員只認名稱，任何人改成同名都會有權限，所以只適合區域網路。

## 模式

| 模式 | 內容 |
|---|---|
| 多人感染 | 一般喪屍局 |
| Nemesis | 一個 N 王對抗所有人，N-1 會進化成 N-2 |
| G-Monster | 一個 G 王對抗所有人，G-1 會進化到 G-3 |
| NG | N 王和 G 王一起出現 |

喪屍出現時，會從人類隨機抽出 Leon、Claire、Ada 和免疫者四個 Leader。

## 按鍵和指令

| 輸入 | 功能 |
|---|---|
| `M` | 主選單 |
| `N` | 夜視 |
| `E` / `G` | N 王射火箭 / 加速 |
| `/shop` | 商城 |
| `/skill` | 技能 |
| `/upgrade` | 用 1 SP 買 ATK +1% |
| `/armor` | 用 10 SP 買 AGH999 |
| `/unstuck` | 卡住時脫身 |
| `rtv` | 建議換圖 |
| `/adminmenu` | 管理員選單 |

管理員還有抓人、飛索和盪繩。在遊戲控制台輸入一次，遊戲就會記住。`F` 原本是手電筒，`C` 是無線電：

```
bind v "+grab"
bind f "+hook"
bind c "+rope"
```

## 設定

地圖和人數在 `docker-compose.yml`，其他都在 `cstrike/addons/amxmodx/configs/`：

| 檔案 | 內容 |
|---|---|
| `zombieplague.cfg` | 模式機會、王的數值、燈光 |
| `zombieplague.ini` | 聲音、可買的槍、霧 |
| `zp_extraitems.ini` | 物品的 SP 價錢 |
| `maps.ini` | 可以換的地圖 |

改完重新執行 `docker compose up -d`。
