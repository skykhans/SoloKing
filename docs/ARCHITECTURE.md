# 《王者三国 · SoloKing》技术架构与扩展指南

本文档面向基于 Godot 4.7.2 (`GDScript`) 维护或扩展本项目的开发者，说明核心模块职责、战斗结算链路、AI/寻路架构以及新增英雄的接入方式。

---

## 1. 核心架构分层

```text
Autoloads:
  ├── GameState (scripts/core/GameState.gd)   # 模式/选将配置、SystemFont 主题、全局样式
  └── AudioSynth (scripts/audio/AudioSynth.gd) # 16-bit PCM 程序化 AudioStreamWAV 合成池

Scenes:
  ├── MainMenu.tscn (MainMenu.gd)             # 选将大厅 + SubViewport 3D 展示台
  └── BattleArena.tscn (BattleArena.gd)       # 战场总控：波次刷新、碰撞/分离、视野、胜负结算

Combat & Entities (继承自 UnitBase):
  ├── UnitBase.gd       # 属性、护盾、控制(眩晕/减速/击退/霸体)、伤害减免、草丛隐匿、肢体动画
  ├── HeroUnit.gd       # 升级经验、6格装备、技能CD/充能、5位英雄专属机制、回城/召唤师技能
  ├── HeroAI.gd         # 分路推进、清野、避塔决策、英雄连招、A*寻路与集结响应
  ├── MinionUnit.gd     # 近战/弩兵/攻城车/超级兵兵线 AI（0.14~0.22s 降频索敌）
  ├── JungleMonster.gd  # 双Buff/野怪/河道之灵/暴君/暗影主宰（脱战拉回回血）
  └── TowerUnit.gd      # 塔防仇恨优先队列、无兵线70%减伤护盾、渐进伤害与激光锁定线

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
- 护盾优先级：所有非真实/穿透伤害均先由 `shield` 池吸收，吸收后若剩余伤害仍大于 0 再扣减 `hp`。
- 仇恨与助攻归因：`recent_hero_hits` 记录 10 秒内攻击过该单位的敌方英雄，用于击杀时自动结算助攻与经济；防御塔则在 `BattleArena.on_unit_damaged` 中排除 `burn` / `thorns` 持续伤害，且仅当友方英雄位于防御塔保护圈内受攻击时切换仇恨。

### 2.2 地形碰撞与寻路 (`NavGrid` + `BattleArena.resolve_unit_position`)
- 地形障碍采用 2D 轴对齐矩形（中心 + 半宽高）进行高频滑动碰撞解析；
- 寻路层 `NavGrid` 使用 `AStarGrid2D` 以 `2.0m` 粒度建立阻挡网格（按英雄半径外扩 `0.85m`），先执行 `has_clear_line` 快速直行判断，跨障碍物时再计算路径并做共线/视线拉直，同时服务于 **玩家右键点击移动** 与 **AI 跨野区寻路**。

### 2.3 渲染与性能优化设计
- **阴影裁剪**：地面、河道、草丛、光环与临时特效均关闭 `cast_shadow`，太阳光使用正交单级阴影（`SHADOW_ORTHOGONAL`，最大距离 `58m`）。
- **网格与材质复用**：`HeroMeshFactory` 与 `SkillVFX` 对几何体 Mesh 和 `StandardMaterial3D` 进行字典缓存，减少运行期 GPU 缓冲分配。
- **逻辑与 UI 降频**：小兵与防御塔索敌间隔为 `0.14~0.22s`；小地图 20Hz 重绘；圆形技能按钮仅在状态或 0.1s 精度冷却变化时重绘；头顶投影血条先做视口范围裁剪再绘制。

---

## 3. 如何新增一位三国英雄（扩展清单）

1. **定义数据**：在 [HeroData.gd](file:///c:/Test/SoloKing/scripts/data/HeroData.gd) 的 `HERO_ORDER` 与 `HEROES` 字典中新增英雄条目（如 `"zhaoyun"`），填好基础成长属性、推荐装备与被动/Q/E/R 描述。
2. **制作 3D 模型**：在 [HeroMeshFactory.gd](file:///c:/Test/SoloKing/scripts/entities/HeroMeshFactory.gd) 的 `build_hero_visual()` 中增加分支（例如 `_build_zhaoyun`），可复用 `LeftLeg`、`RightLeg`、`WeaponPivot`、`CapePivot` 命名节点以自动获得跑动与挥砍动画。
3. **实现技能与被动**：
   - 在 [HeroUnit.gd](file:///c:/Test/SoloKing/scripts/entities/HeroUnit.gd) 的 `perform_basic_attack`、`cast_skill` 和 `_process_hero_timers` 中加入新英雄 `hero_id` 的战斗逻辑。
   - 在 [BattleHUD.gd](file:///c:/Test/SoloKing/scripts/ui/BattleHUD.gd) 的被动指示文本及 [HeroPortraitBadge.gd](file:///c:/Test/SoloKing/scripts/ui/HeroPortraitBadge.gd) 中添加对应徽章装饰。
4. **补充 AI 连招**：在 [HeroAI.gd](file:///c:/Test/SoloKing/scripts/entities/HeroAI.gd) 的 `_try_hero_skills` 添加该英雄的 AI 技能释放条件。
5. **无头验证**：运行 `Godot_v4.7.2-stable_win64_console.exe --headless --path c:\Test\SoloKing --quit` 及自动化测试脚本验证无报错。
