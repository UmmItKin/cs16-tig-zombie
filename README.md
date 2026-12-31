# TIG：CS 1.6 喪屍場復刻計劃

> 目標是 **100% 復刻** 經典的 **[TiGservers.com] CS 1.6 伺服系列：#11 喪屍場（ZM|biohazard）**。

參考影片是 [Rtwg6HNA-qw](https://www.youtube.com/watch?v=Rtwg6HNA-qw)：伺服器 `ZM|biohazard`，位址 `hk1.tig.hk:27021`，地圖 `zm_toxic_house`。

這個專案想重現當年在 TiG 玩喪屍場的回憶，包括玩法、模式、模型、聲音和畫面。

**目前進度**：可以開伺服器玩，影片、舊截圖和 TiG 筆記裡看得到的玩法大多已完成。有些數值沒有資料，是估計的。完整清單和未完成的部分見 [TODO.md](./TODO.md)（英文）。

## 開伺服器

### Docker（建議）

需要 Docker 和 Docker Compose。HLDS 會在建置時從 Steam 下載，其他檔案都在這個專案裡。

1. 在專案根目錄建立 `.env`：

   ```shell
   HOST_IP=127.0.0.1
   ADMIN_NAME=你的遊戲名稱
   ```

   - `HOST_IP`：玩家連得到的位址。只在自己電腦玩用 `127.0.0.1`，給區域網路的人玩就填這台電腦的區域網路 IP。
   - `ADMIN_NAME`：用這個名稱進場的人就是管理員。它只認名稱，任何人改成同名都會有權限，所以只適合區域網路。

2. 建置並啟動：

   ```shell
   docker compose up -d --build
   ```

3. 在遊戲主控台輸入 `connect 127.0.0.1:27015`，或換成你的 `HOST_IP`。

伺服器附帶：

- 10 個 YaPB 機械人，不會說話。
- HTTP 快速下載（8080 埠），玩家不用慢慢等模型和聲音。
- SP、RP、等級和技能的存檔，放在 `tig-vault` volume，重開伺服器也會保留。

預設地圖和人數在 `docker-compose.yml` 的 `MAP` 和 `MAXPLAYERS`。只收 TIG 的地圖，清單在 `configs/maps.ini`：`zm_toxic_house`、`zm_toxic_house_mirr`、`zm_handsome_wing_v2`、`zm_comp_mp5` 和 `zm_brambor`。這些地圖沒有現成的機械人路線檔，用的是自動分析的結果，所以機械人比較被動。

### 管理員選單

按 `M` 再選 `9`，或輸入 `/adminmenu`：

| 鍵 | 功能 |
|---|---|
| 1 | 感染，或變回人類 |
| 2 / 3 | 變成 N 王 / G 王 |
| 4 | 復活玩家 |
| 5 | 開始遊戲模式 |
| 6 / 7 | 更換地圖 / 投票換圖 |
| 8 | 給予 100 SP |
| 9 | 踢出、封鎖、伺服器設定 |

### 手動安裝

1. 先裝好 HLDS、Metamod、AMXX 1.9.0 和 Zombie Plague 5.0 patched。
2. 把這個專案的 `cstrike` 資料夾覆蓋到伺服器的 `cstrike`。
3. 編譯 `cstrike/addons/amxmodx/scripting/` 的 `.sma`，把 `.amxx` 放進 `cstrike/addons/amxmodx/plugins/`。
4. 啟動：

   ```shell
   ./hlds_run -game cstrike +map zm_toxic_house +maxplayers 32 -insecure
   ```

`Dockerfile` 還會修改幾個原版 ZP 檔案，例如勝利字句，以及 Leader 和 Supporter 的免費購買。手動安裝要自己照做，否則會少了這些功能。

## 遊戲模式

每局開場倒數 10 秒，期間可以自由走動，然後隨機選一個模式：

| 模式 | 大約機會 | 內容 |
|---|---|---|
| 多人感染 | 25% | 一般喪屍局，頭屍有一個免費屍彈 |
| Nemesis（N 王） | 33% | 一個玩家變 N 王，其他人是人類 |
| G-Monster（G 王） | 33% | 一個玩家變 G 王，其他人是人類 |
| NG | 8% | 一個 N 王加一個 G 王，對抗其他人 |

除了多人感染，同一個模式不會連續出現兩局，所以實際比例會有些出入。機會可以在 `zombieplague.cfg` 的 `zp_nemesis_chance`、`zp_gmonster_chance` 和 `zp_ng_chance` 調整。

N 王來自 Resident Evil 3，G 王（William Birkin）來自 Resident Evil 2，所以兩者各有自己的模式。原版 TiG 的 NG 混合模式也有保留。

### N 王

- **N-1**：直接扣血，AP 擋不住。左右鍵都是重擊，有機會一擊必殺。按 `R` 射火箭，火箭彈要用 SP 買，每 15 秒可射一發。
- **N-2**：血量低於 1000 時進化。同時扣血和扣 AP，同樣有機會一擊必殺。
- 損失的血量會變成 AP。儲滿 1000 AP 後按 `G` 加速 7 秒，N-2 在加速期間無敵，也推不動。

### G 王

- **G-1**：先扣 AP，有一半機會一擊必殺。AP 可以擋住一次，但會清零。
- **G-2**：只扣 AP，而且是三倍。人類沒有 AP 時，再中一下就會變喪屍。
- **G-3**：只扣血，而且是三倍。人類會直接死，不會變喪屍。只有 G-3 會被打死。
- 每 25 秒得到一個屍王彈，扣 100 AP 並令人中毒，沒有 AP 的人直接變喪屍。中毒的人血量低於 30 會死。

N 王和 G 王每次進化都會響警笛、補滿血，並有幾秒加速和無敵（N-2 和 G-2 是 3 秒，G-3 是 5 秒）。N 王的提示是紅色，G 王是紫色。

## 人類

### Leader

喪屍出現時，從剩下的人類隨機抽四個，不能自己選。

| Leader | HP | AP | 特點 |
|---|---|---|---|
| RPD Leon Kennedy | 600 | 500 | 有火、冰、光彈；Ada 在 1 米內時 ATK +30% |
| Claire Redfield | 500 | 600 | 有火、冰、光彈 |
| Ada Wong | 500 | 0 | 讓身邊的 Leon 變強 |
| 免疫者 Leader | 450 | 400 | 影片中的免疫者 |

- 四人都有 AK-47 和一把 7 發的左輪，左輪沒有後備子彈。
- 左輪一槍打死普通喪屍。頭屍和王不會被一槍打死。
- 只有 Leon 和 Claire 的冰彈可以冰住 N 王和 G 王。
- Claire 和 Ada 使用女手模型。女聲（受傷、換彈、感染）只有她們兩個有。

### 普通人類

開場時沒有類別，只能選手槍，也不能買槍。喪屍出現後，沒有抽中 Leader 的人平均分成 Classic Human（100 HP）和特種部隊 Supporter（350 HP），這時才可以選長槍。Supporter 和 Leader 買槍、買子彈和買冰彈都不用 SP。

- 沒有 AP 時被抓會扣血和中毒，中毒時畫面閃紫色，每秒扣血、有受傷聲，走路也會頓一下，血量歸零就會變喪屍。中毒不會自己好，只有 AGH999 能解毒。N 王不會令人中毒。
- 刀的右鍵可以推開喪屍，推到普通喪屍加 1 SP。

## 喪屍種類

| 種類 | HP | 特點 |
|---|---|---|
| Infected | 400 | 跑得很快 |
| Horde | 800 | 血多，走得慢 |
| Scarer | 600 | 很難推開 |
| Hunter | 400 | 跳得高，會爬牆 |

頭屍的血量是兩倍。

喪屍之間、人類之間可以互相穿過，敵人不行。夜視顏色：普通喪屍黃色，N 王紅色，G 王紫色。

### 特別喪屍

多人感染局的中途，新變成的喪屍有 10% 機會成為特別喪屍，每種每局最多一隻。畫面左邊會出現 `Morpheus Detected` 之類的字。

| 種類 | HP | 特點 |
|---|---|---|
| Morpheus | 每名玩家 600 | 跑得快 |
| Combiner | 每名玩家 600 | 儲到 500 AP 按 `G`，加速 7 秒並且無敵；不能買無敵 |
| Boomber | 400 | 按 `G` 自爆，附近的人扣 100 AP 並中毒，沒有 AP 就變喪屍 |

血量是按 25 人等於 15000 推算的。三種都沒有找到原版模型，暫時用普通喪屍的模型。

## SP、RP、等級和技能

- **SP**：每造成 300 點傷害得 1 SP（VIP 是 280），用來買物品和 ATK。
- **RP**：每殺一隻喪屍得 3 RP，新玩家有 205 RP，用來買商城物品。
- **等級**：殺喪屍得 EXP，每級得 1 點技能點。
- **Combo**：連續殺 5 隻喪屍，士氣升一級。
- **技能**：可以學跳躍上升、速度提升和擊退喪屍。三樣學齊後 ATK +1%，可以推動無敵喪屍和王，並可以在專體和專耐之間選一個。

## 指令和按鍵

| 輸入 | 功能 |
|---|---|
| `M` | 遊戲主選單 |
| `N` | 開關夜視（要先買） |
| `/shop` | 商城 |
| `/skill` | 技能 |
| `/upgrade` | 用 1 SP 買 ATK +1% |
| `/potion` | 用 80 RP 買 1 小時體力藥水 |
| `/armor` | 用 10 SP 買 AGH999 |
| `/vip` | VIP 說明 |
| `/unstuck` | 卡住時脫身 |
| `rtv` | 建議換圖，六成玩家同意就開始投票 |
| `/adminmenu` | 管理員選單 |

`M` 和 `N` 是 CS 的預設按鍵。

## 專案結構

```
.
├── Dockerfile                # 伺服器和快速下載兩個映像檔
├── docker-compose.yml
├── docker-entrypoint.sh
├── TODO.md                   # 完整功能清單和進度
├── vendor/                   # Metamod、ZP、YaPB 的原版壓縮檔，建置時用
├── local/                    # 自己的參考資料，不進 git
└── cstrike/                  # 只放 TIG 自己的檔案
    ├── addons/amxmodx/
    │   ├── configs/          # 數值、價錢和插件清單
    │   └── scripting/        # .sma 原始碼
    ├── addons/yapb/          # 地圖的機械人路線
    ├── maps/                 # TIG 地圖，貼圖是旁邊的 .wad
    ├── models/               # 玩家、喪屍、手和武器模型
    ├── sound/                # TiG 的聲音和音樂
    ├── sprites/              # 爆炸和地圖效果
    └── gfx/                  # 觀戰時的 TIG 標誌
```

主要插件：

| 檔案 | 內容 |
|---|---|
| `zp50_zombie_stages.sma` | N-1、N-2、G-1、G-2、G-3 的規則 |
| `zp50_nemesis_moves.sma` | N 王的火箭、加速和聲音 |
| `zp50_gvirus_monster.sma` | G 王的模型、聲音和屍王彈 |
| `zp50_gamemode_gmonster.sma`、`zp50_gamemode_ng.sma` | G-Monster 和 NG 模式 |
| `zp50_stage_music.sma` | N 王和 G 王各階段的音樂 |
| `zp50_class_zombie_tig.sma`、`zp50_hunter_moves.sma` | 四種喪屍 |
| `zp50_special_zombies.sma` | Morpheus、Combiner 和 Boomber |
| `zp50_admin_menu.sma`、`zp50_rtv.sma` | 管理員選單和 `rtv` |
| `zp50_round_leader.sma`、`zp50_leader_weapons.sma` | 抽 Leader 和派武器 |
| `zp50_poison.sma` | 中毒 |
| `zp50_semiclip.sma` | 同類可以互相穿過 |
| `zp50_sp_exp.sma` | SP、RP、等級、Combo、HUD 和商城 |
| `zp50_skills.sma` | 技能 |
| `zp50_item_*.sma` | 物品和購買規則 |
| `zp50_main_menu.sma` | `M` 選單 |

想改數值，先看 `cstrike/addons/amxmodx/configs/`：

- `zombieplague.cfg`：模式機會、N 王數值、夜視、燈光等。
- `zombieplague.ini`：聲音、可買的槍、霧等。
- `zp_extraitems.ini`：物品的 SP 價錢。
- `plugins-zp50_ammopacks.ini`：載入哪些插件，次序有影響。
