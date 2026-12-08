# 《王者三国 · SoloKing》技术架构与扩展指南

本文档面向基于 Godot 4.7.2 (`GDScript`) 维护或扩展本项目的开发者，说明核心模块职责、战斗结算链路、AI/寻路架构以及新增英雄的接入方式。

---

## 1. 核心架构分层

```text
Autoloads:
  ├── GameState (scripts/core/GameState.gd)   # 模式/选将配置、SystemFont 主题、user://save_data.json 持久化
  └── AudioSynth (scripts/audio/AudioSynth.gd) # 16-bit PCM 程序化 AudioStreamWAV 音效池与五声音阶循环战歌 BGM

Scenes:
  ├── MainMenu.tscn (MainMenu.gd)             # 选将大厅(含原画背景/战绩档案/设置弹窗) + SubViewport 3D 展示台
  └── BattleArena.tscn (BattleArena.gd)       # 战场总控：波次、宏观AI团战、高地回防、视野、MVP与胜负结算

Combat & Entities (继承自 UnitBase):
  ├── UnitBase.gd       # 属性、护盾、控制(眩晕/减速/击退/霸体)、伤害减免、草丛隐匿、肢体动画
  ├── HeroUnit.gd       # 升级经验、散件折价合成商店、技能CD/充能、7位英雄专属机制、回城/召唤师技能
  ├── HeroAI.gd         # 分路推进、清野争夺、防塔边抖动后撤、龙坑团战与高地急防集结
  ├── MinionUnit.gd     # 近战/弩兵/攻城车/超级兵兵线 AI（0.14~0.22s 降频索敌）
  ├── JungleMonster.gd  # 双Buff/野怪/河道之灵/暴君/暗影主宰（脱战回血与Boss群伤扫击）
  └── TowerUnit.gd      # 塔防仇恨优先队列、无兵线70%减伤护盾、渐进伤害、炮口火光与激光锁定线

Map, Art & HUD:
  ├── MapConfig.gd      # 5v5 / 1v1 对称坐标（基于 x=z 镜像反射）、塔位/野区/草丛定义
  ├── MapBuilder.gd     # 地形、桥梁宫灯、山崖松树、泉水战旗、动态草丛
  ├── NavGrid.gd        # 基于 AStarGrid2D 的 2m 栅格寻路 + 视线拉直
  ├── ArtMaterials.gd   # 内存生成的程序化贴图与河道波纹 ShaderMaterial
  ├── HeroMeshFactory.gd# 缓存共享 Mesh/Material 的 3D 角色与建筑拼装工厂
  └── BattleHUD.gd      # 投影血条(1000HP刻度)、飘字、MinimapWidget、SkillWheelButton、商店/战绩
```

---

## 2. 关键系统原理

### 2.1 伤害与防御公式 (`UnitBase.take_damage`)
- 物理与法术免伤采用王者荣耀式平滑曲线：
  $$\text{减伤系数} = \frac{600}{600 + \text{有效抗性}}$$
  - 物理有效抗性：$\max(0, \text{armor} - \text{armor\_pen})$
  - 法术有效抗性：$\max(0, \text{mr} \cdot (1 - \text{magic\_pen\_pct}) - \text{magic\_pen})$
- 护盾优先级：所有非真实/穿透伤害均先由 `shield` 池吸收，吸收后若剩余伤害仍大于 0 再扣减 `hp`；反伤刺甲等受击反制 `on_hit_item_reactions` 基于 `final_dmg + absorbed`（护盾与生命合计承伤）结算，持盾期间同样生效。
- 仇恨与击杀/助攻归因：`recent_hero_hits` 记录 10 秒内攻击过该单位的敌方英雄。若防御塔或小兵击杀敌方英雄，`BattleArena.on_unit_killed` 会通过 `HeroUnit.get_recent_killer_hero(10.0)` 将击败人头与赏金正确归属于 10 秒内最后伤害该目标的敌方英雄；其余 10 秒内参与者自动获助攻收益。防御塔则在 `BattleArena.on_unit_damaged` 中排除 `burn` / `thorns` 持续伤害，且仅当友方英雄位于防御塔保护圈内受攻击时切换仇恨。

### 2.2 地形碰撞与寻路 (`NavGrid` + `BattleArena.resolve_unit_position`)
- 地形障碍采用 2D 轴对齐矩形（中心 + 半宽高）进行高频滑动碰撞解析；
- 寻路层 `NavGrid` 使用 `AStarGrid2D` 以 `2.0m` 粒度建立阻挡网格（按英雄半径外扩 `0.85m`），先执行 `has_clear_line` 快速直行判断，跨障碍物时再计算路径并做共线/视线拉直，同时服务于 **玩家右键点击移动** 与 **AI 跨野区寻路**。

### 2.3 渲染与性能优化设计
- **阴影裁剪**：地面、河道、草丛、光环与临时特效均关闭 `cast_shadow`，太阳光使用正交单级阴影（`SHADOW_ORTHOGONAL`，最大距离 `58m`）。
- **网格与材质复用**：`HeroMeshFactory` 与 `SkillVFX` 对几何体 Mesh 和 `StandardMaterial3D` 进行字典缓存，减少运行期 GPU 缓冲分配。
- **逻辑与 UI 降频**：小兵与防御塔索敌间隔为 `0.14~0.22s`；小地图 20Hz 重绘；圆形技能按钮仅在状态或 0.1s 精度冷却变化时重绘；英雄、小兵、野怪与防御塔头顶投影血条均先做视口范围裁剪后再绘制，护盾叠层裁剪至血条宽度内避免溢出。

---

## 3. 如何新增一位三国英雄（扩展清单）

1. **定义数据**：在 [HeroData.gd](file:///c:/Test/SoloKing/scripts/data/HeroData.gd) 的 `HERO_ORDER` 与 `HEROES` 字典中新增英雄条目（如 `"zhaoyun"`），填好基础成长属性、推荐装备与被动/Q/E/R 描述。
2. **制作 3D 模型**：在 [HeroMeshFactory.gd](file:///c:/Test/SoloKing/scripts/entities/HeroMeshFactory.gd) 的 `build_hero_visual()` 中增加分支（例如 `_build_zhaoyun`），可复用 `LeftLeg`、`RightLeg`、`WeaponPivot`、`CapePivot` 命名节点以自动获得跑动与挥砍动画。
3. **实现技能与被动**：
   - 在 [HeroUnit.gd](file:///c:/Test/SoloKing/scripts/entities/HeroUnit.gd) 的 `perform_basic_attack`、`cast_skill` 和 `_process_hero_timers` 中加入新英雄 `hero_id` 的战斗逻辑。
   - 在 [BattleHUD.gd](file:///c:/Test/SoloKing/scripts/ui/BattleHUD.gd) 的被动指示文本及 [HeroPortraitBadge.gd](file:///c:/Test/SoloKing/scripts/ui/HeroPortraitBadge.gd) 的 `FRAMES` 区域表与图集分支中注册对应头像切片（默认读取 `hero-portraits.res` 与 `reinforcement-portraits.res`，未知 ID 安全回退至 `FRAMES["liubei"]`）。
4. **补充 AI 连招与选将偏好**：在 [HeroAI.gd](file:///c:/Test/SoloKing/scripts/entities/HeroAI.gd) 的 `_try_hero_skills` 与 [BattleArena.gd](file:///c:/Test/SoloKing/scripts/scenes/BattleArena.gd) 的 `_pick_team_mates` 分路偏好多选池中注册该英雄。
5. **无头验证**：运行 `Godot_v4.7.2-stable_win64_console.exe --headless --path c:\Test\SoloKing --quit` 及自动化测试脚本验证无报错。
