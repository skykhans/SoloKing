将精细 3D 模型（.glb / .gltf / .tscn / .scn）放入对应子目录即可自动替换默认的程序化积木模型，无需改代码：

1. 英雄（assets/models/heroes/ 或 user://models/heroes/）
   - liubei.glb / guanyu.glb / machao.glb / zhangfei.glb / zhugeliang.glb / huangzhong.glb / daqiao.glb
   - 可选史诗皮肤：<英雄id>_epic.glb（例如 liubei_epic.glb）

2. 小兵（assets/models/minions/ 或 user://models/minions/）
   - melee.glb（近战兵）/ ranged.glb（远程兵）/ siege.glb（炮车）/ super.glb（超级兵）
   - 可选分阵营变体：melee_blue.glb / melee_red.glb 等

3. 野怪（assets/models/monsters/ 或 user://models/monsters/）
   - wolf.glb / boar.glb / river_spirit.glb / blue_buff.glb / red_buff.glb
   - 首领：boss_tyrant.glb（暴君）/ boss_overlord.glb（主宰）/ boss_storm.glb（风暴龙王）
   - 可选暗影进化变体：boss_tyrant_t1.glb / boss_overlord_t1.glb

4. 植物与岸边小景（assets/models/plants/ 或 user://models/plants/）
   - 树木：pine.glb（或 tree.glb）—— 自动合批绘制并对齐地面/崖顶
   - 草丛：bush.glb（或 grass.glb）—— 自动保留进入草丛半透明隐匿淡出
   - 河岸点缀（可选）：lotus.glb（睡莲）/ reed.glb（芦苇）/ river_rock.glb（河石）

5. 河道（assets/models/map/ 或 user://models/map/）
   - river.glb —— 自动对齐河道尺寸与旋转；若同目录 river.json 设 "keep_river_shader": true，会保留内置流动水波着色器

可选参数微调（同目录同名 .json，例如 liubei.json / river.json）：
  { "height": 2.04, "yaw_deg": 180, "y_offset": 0.0 }

内置动作自动匹配（英雄/小兵/野怪含 AnimationPlayer 时生效）：
  - idle/stand/wait/breath -> 待机循环
  - run/walk/move/sprint -> 移动循环（随移速调节速度，离屏自动暂停省算力）
  - attack/slash/hit/cast/fire/swing -> 普攻触发
  - death/die -> 阵亡动作
