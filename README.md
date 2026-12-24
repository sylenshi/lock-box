# LOCKBOX · 末班值班室

一款第一人称 3D 密室悬疑解谜游戏（仅网页版）。你在深夜的值班室里醒来，需要从线索中找出密码、打开柜子、拿到门禁卡，在警报结束前刷卡离开。

A first-person 3D escape-room mystery game (web build only). Wake up in a night-shift duty room, piece together clues to find the codes, unlock the locker, pick up the access card, and swipe out before the alarm ends.

仓库 / Repository: https://github.com/sylenshi/lock-box

## 目录结构 / Project structure

```
.
├── project.godot          # 工程配置 / Godot project settings
├── export_presets.cfg     # 仅保留 Web 导出预设 / Web export preset only
├── export/
│   └── web_shell.html     # 自定义网页外壳（中文加载页、键位与电脑端提示）
├── scenes/
│   └── main.tscn          # 主场景 / main scene
├── scripts/
│   ├── main.gd            # 主流程、解谜、压迫事件、结局、鼠标锁定提示
│   ├── player.gd          # 第一人称移动与视角
│   ├── interactable.gd    # 可交互物
│   ├── game_state.gd      # 全局状态（autoload）
│   └── perf_merge_static.gd  # 静态网格合并（autoload）
├── assets/
│   ├── models/            # 房间、角色、第一人称手臂模型（.glb）与贴图
│   ├── audio/             # 16 个音效（.wav）
│   ├── fonts/             # 子集化中文字体 NotoSansCJKsc-Bold-subset.otf 及其 OFL.txt 许可
│   └── shaders/           # 暗角着色器
├── README.md
└── THIRD_PARTY_LICENSES.md  # 第三方资源许可 / third-party licenses
```

`*.import` 与 `*.uid` 文件是 Godot 的资源导入设置和资源标识，请一并保留。
The `.godot/` folder is an import cache and is not committed; Godot regenerates it on first open.

## 获取源码 / Get the source

```bash
git clone https://github.com/sylenshi/lock-box.git
cd lock-box
```

## 在 Godot 中打开 / Open in Godot

1. 安装 Godot **4.8 stable**（本工程使用 4.8 制作）。
2. 打开 Godot 项目管理器，选择“导入”，选中本目录下的 `project.godot`。
3. 首次打开会自动导入资源（生成 `.godot/`），完成后按 F5 运行。

## 导出网页版 / Export the Web build

1. 在 Godot 中安装与 4.8 对应的导出模板（编辑器 → 管理导出模板）。
2. 菜单“项目 → 导出…”，选择唯一的 **Web** 预设，导出到 `../web/index.html`。
3. 命令行方式：
   ```bash
   mkdir -p ../web
   godot --headless --path . --export-release "Web" ../web/index.html
   ```

网页版需要通过 HTTP 服务打开，不能直接双击 `index.html`：

```bash
cd ../web
python3 -m http.server 8000
# 然后用电脑浏览器打开 http://localhost:8000/index.html
```

## 操作 / Controls

| 按键 | 功能 |
|---|---|
| `WASD` | 移动 |
| 鼠标 | 转动视角（先点击画面锁定鼠标） |
| `E` / 左键 | 交互；关闭值班日志、寻人启事、密码面板 |
| `F` | 开关手电 |
| `1`–`5` | 选择道具 |
| `Shift` | 加速 |
| `Esc` | 释放鼠标（再点一下画面可重新锁定） |
| `R` | 结局后重新开始 |

建议使用电脑浏览器与鼠标游玩。

## 第三方资源许可 / Third-party licenses

游戏内中文字体 `assets/fonts/NotoSansCJKsc-Bold-subset.otf` 是 Google / Adobe **Noto Sans CJK SC** Bold 的子集，按 **SIL Open Font License 1.1** 分发。完整许可文本见 [`assets/fonts/OFL.txt`](assets/fonts/OFL.txt)，汇总见 [`THIRD_PARTY_LICENSES.md`](THIRD_PARTY_LICENSES.md)。

The in-game Chinese font `assets/fonts/NotoSansCJKsc-Bold-subset.otf` is a subset of **Noto Sans CJK SC** Bold by Google / Adobe, distributed under the **SIL Open Font License 1.1**. See [`assets/fonts/OFL.txt`](assets/fonts/OFL.txt) and [`THIRD_PARTY_LICENSES.md`](THIRD_PARTY_LICENSES.md).
