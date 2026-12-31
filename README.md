# 闪刀姬 · 空域

游戏王闪刀姬同人游戏，用 Godot 4.7.2 制作的横版空战游戏。

[下载 Windows 版](https://github.com/Twink1e666/Sky-Striker-Airspace/releases/latest) · [查看历次更新](https://github.com/Twink1e666/Sky-Striker-Airspace/releases)

WASD 移动，鼠标瞄准，左右键攻击，空格闪避，E 格挡，Q 换装，X 切换武器模式。大厅按 T 重温教程，F3 进入直播双子。键位可在设置中修改。

### 新关卡与机甲

- **恶魔城堡的陷阱**。在直播双子秘密口令处输入 `silver`。穿过移动回廊，击败恶魔像、执事和双女仆。拉比林斯初战随机使用巨斧或双剑，决战换用另一把武器。
- **壹世坏-珍珠世界**。口令 `tear`。三名精英随机轮战，随后迎战雷诺哈特或琪多卡洛斯。两位首领均有觉醒形态。
- **零露支援**。新增追踪宝石、近身连斩、交闪零式与双纽闪门。近战命中积累攻速，远程命中积累伤害。连续无伤每 15 秒提高 5% 伤害和回能，最高 30%。
- 解锁后可按 F2 直接挑战，按 F1 进入「隐藏关模拟」练习各形态。

### 战斗反馈与界面

- 近战和远程伤害分开显示，短时间内的连续攻击合并计数。重击增加定向震动和冲击声，首领失衡时会迸出金色碎片。
- 屏幕边缘和机体旁的红弧标出来袭方向。完全吸收伤害时只显示护盾反馈，精准弹反的火花为金色。
- 暂停后按左右键或点击页签查看操作、武装与机制。F1 训练场分为「武装配置」「战场调试」「隐藏关模拟」三页。
- 珍珠世界两条路线的首领及觉醒形态生命值均再下调约 5%。雷诺哈特 54,900，卡雷多哈特 67,000，琪多卡洛斯 53,700，露露卡洛斯 65,100。精英、召唤物与觉醒阈值保持不变。

### v0.5.0 战斗调整

- **白银城**新增 12 招。机关增至八种，每轮打乱顺序。困难双剑首次突进前摇缩至 0.41 秒，四闪追击间隔中的预警为 0.30 秒。避开钟摆锤头，躲进时针中央，注意双闸两侧的错位缺口。
- **珍珠世界**两位觉醒首领生命值下调 5%。「归墟」和「珠泪圣域」先用两道声波推开近身玩家，推动期间无敌，再放双层潮环。每组攻击结束后留出退潮反击时间。
- **码丽丝**一阶段改按实际扣血换装。单一形态造成 15% 伤害触发，多形态累计 30% 触发。二阶段更频繁地补充扑克兵，双卒继续轮流出招。
- **雫空 B**护体每 15 秒可触发一次。每抵挡 1 点伤害消耗 1.5 EN，保留 500 EN。换装不会刷新护体冷却。

### 从源代码运行

用 Godot 4.7.2 导入 `project.godot`，按 F5 运行。导出时选择 Windows Desktop，生成单文件程序。自动化战斗测试位于 `tests/`，可在项目根目录运行以下命令。

```sh
godot --headless --import
godot --headless --script res://tests/refinement.gd
godot --headless --script res://tests/lab.gd
godot --headless --script res://tests/pearl.gd
godot --headless --script res://tests/silver.gd
godot --headless --script res://tests/pearl_pressure.gd
godot --headless --script res://tests/malice.gd
godot --headless --script res://tests/energy.gd
godot --headless --script res://tests/secret_reel.gd
```

运行 `godot --audio-driver Dummy --script res://tests/visuals.gd` 可检查主线和隐藏关的绘制与训练场按钮布局。测试使用独立存档，不录制视频。

[许可说明](LICENSE) 适用于原创源代码。角色、插画、音乐等第三方素材的权利归各自权利人所有。
