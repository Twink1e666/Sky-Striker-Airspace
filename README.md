# 闪刀姬 · 空域

游戏王闪刀姬同人游戏，用 Godot 4.7.2 制作的横版空战游戏。

[下载 Windows 版](https://github.com/Twink1e666/Sky-Striker-Airspace/releases/latest) · [查看历次更新](https://github.com/Twink1e666/Sky-Striker-Airspace/releases)

WASD 移动，鼠标瞄准，左右键攻击，空格闪避，E 格挡，Q 换装，X 切换武器模式。大厅按 T 重温教程，F3 进入直播双子。键位可在设置中修改。

### 新关卡与机甲

- **恶魔城堡的陷阱**。在直播双子秘密口令处输入 `silver`。穿过移动回廊，击败恶魔像、执事和双女仆。拉比林斯初战随机使用巨斧或双剑，决战换用另一把武器。
- **壹世坏-珍珠世界**。口令 `tear`。三名精英随机轮战，随后迎战雷诺哈特或琪多卡洛斯。两位首领均有觉醒形态。
- **零露支援**。新增追踪宝石、近身连斩、交闪零式与双纽闪门。近战命中积累攻速，远程命中积累伤害。连续无伤每 15 秒提高 5% 伤害和回能，最高 30%。
- 解锁后可按 F2 直接挑战，按 F1 进入「隐藏关模拟」练习各形态。

### 本轮战斗调整

- **白银城**新增 12 招。机关增至八种，每轮打乱顺序。困难双剑首次突进前摇缩至 0.41 秒，四闪追击间隔中的预警为 0.30 秒。避开钟摆锤头，躲进时针中央，注意双闸两侧的错位缺口。
- **珍珠世界**两位觉醒首领生命值下调 5%。「归墟」和「珠泪圣域」先用两道声波推开近身玩家，推动期间无敌，再放双层潮环。每组攻击结束后留出退潮反击时间。
- **码丽丝**一阶段改按实际扣血换装。单一形态造成 15% 伤害触发，多形态累计 30% 触发。二阶段更频繁地补充扑克兵，双卒继续轮流出招。
- **雫空 B**护体每 15 秒可触发一次。每抵挡 1 点伤害消耗 1.5 EN，保留 500 EN。换装不会刷新护体冷却。

### 从源代码运行

用 Godot 4.7.2 导入 `project.godot`，按 F5 运行。导出时选择 Windows Desktop，生成单文件程序。自动化战斗测试位于 `tests/`，可在项目根目录运行以下命令。

```sh
godot --headless --import
godot --headless --script res://tests/silver.gd
godot --headless --script res://tests/pearl_pressure.gd
godot --headless --script res://tests/malice.gd
godot --headless --script res://tests/energy.gd
godot --headless --script res://tests/secret_reel.gd
```

[许可说明](LICENSE) 适用于原创源代码。角色、插画、音乐等第三方素材的权利归各自权利人所有。
