# 雾之湖 · 试玩关

基于东方 Project 的非官方同人弹幕生存射击游戏，正式名称待定。原作归上海爱丽丝幻乐团（ZUN）所有。

Godot 4.6.1、GDScript、兼容渲染器、本地弹幕插件。当前为桌面键鼠单关 MVP。没有背景音乐、音效、存档、局外养成或路线选择。

## 开始试玩

[下载离线试玩版 mist-lake.html](https://github.com/frosttear/touhou-survivor/releases/download/v0.1.0-mvp/mist-lake.html) · [查看所有版本](https://github.com/frosttear/touhou-survivor/releases)

下载后用支持 WebGL 2 和 DecompressionStream 的桌面浏览器打开。已测试 Chromium。左右键或鼠标选择自机，回车出发，H 打开操作说明。

| 按键 | 操作 |
| --- | --- |
| WASD 或方向键 | 移动，自动瞄准最近敌人 |
| Shift | 低速移动，外圈显示擦弹范围，中心红点是受击判定点 |
| E | 灵梦消弹并短暂无敌，魔理沙向最近敌人射出星光炮，冷却 8 秒 |
| 空格 | 灵力满时发动符卡，消弹并攻击全场 |
| 1 / 2 / 3 或鼠标 | 选择升级 |
| P 或 Esc | 暂停，暂停后按 Q 返回选角 |
| R / Esc | 结算时重试或返回选角 |

## 目标与验证

- 道中 65 秒。第 5、17、40、80、125 次击破时，随机提供三项援助。每种最多两级。试着同时选到境界之扇和红莲阵，观察侧翼激光在目标处额外布阵。想要防御时可以选时之怀表，结算对比实际消弹数。
- 每次受击损失一格生命。有一次残机复活机会。贴近敌弹回复灵力。每颗敌弹最多擦一次，反击计数有 0.1 秒间隔，五层反击，受击清零。半灵反击二级将门槛降至三层。
- 两张首领符卡各有独立血条。无伤且未使用空格符卡击破该阶段即可完美收取。E 技能可用。击破第二阶段获胜。
- 连破、擦弹反击、消弹、联动、贯穿、完美收取可提升评价，受击扣一档。C 至 SSS 只用于展示和结算。结算按实际扣血统计援助伤害，红莲阵包含联动火圈的伤害。

## 开发与复测

用 Godot 4.6.1 导入 project.godot 后按 F5。命令行假设可执行文件名为 godot，Web 导出需安装匹配版本的导出模板。

```sh
godot --headless --import
godot --headless --script tests/smoke.gd
mkdir -p build/web
touch build/.gdignore
godot --headless --export-release Web build/web/index.html
python3 tools/offline.py
python3 -m http.server 8000 --directory build/web --bind 127.0.0.1
```

浏览器访问 http://127.0.0.1:8000/ 或直接打开 build/mist-lake.html。单文件打包工具针对 4.6.1 单线程模板，升级引擎时需复测。自动测试用固定种子检查两名自机的胜负、抽卡、重开、联动与消弹计数，失败返回非零退出码。真实手感和难度仍需人工试玩。

- battle.gd 管理战斗和统计。main.gd 负责输入、界面和绘制。addons/danmaku 是本项目编写的轻量弹幕插件，负责发射、运动与绘制。
- 头像取自用户提供的 full.html。背景通过图像生成制作，自机与首领小人基于所提供的头像生成。公开发布前请核对素材来源与使用授权。
- 字体为 Noto CJK 简体子集。改动中文文案后，用安装了 fontTools 的 Python 运行 python3 tools/fonts.py，默认读取 Debian 的 fonts-noto-cjk，也可传入 TTC 目录。许可文本位于 assets/OFL.txt 与 assets/Engine-Licenses.txt。
