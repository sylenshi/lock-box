<div align="center">
  <img src="./docs/lockbox-icon.svg" width="112" alt="LOCKBOX 图标" />

  <h1>LOCKBOX · 末日值班室</h1>

  <p><strong>一款以 90 年代深夜值班室为舞台、可在浏览器中游玩的第一人称 3D 密室悬疑解谜游戏。</strong></p>

  <p>
    <img src="https://img.shields.io/badge/version-1.0.0-2563EB" alt="版本 1.0.0" />
    <a href="./LICENSE"><img src="https://img.shields.io/badge/license-MIT-16A34A" alt="许可证：MIT" /></a>
    <img src="https://img.shields.io/badge/Godot-4.8-478CBF?logo=godotengine&logoColor=white" alt="Godot 4.8" />
    <img src="https://img.shields.io/badge/WebGL-2.0-990000?logo=webgl&logoColor=white" alt="WebGL 2.0" />
    <img src="https://img.shields.io/badge/GDScript-355570?logo=godotengine&logoColor=white" alt="GDScript" />
  </p>

  <p><strong>v1.0.0</strong> · 发布日期：2026-12-24</p>
  <p><a href="./README.md">English</a> · <strong>简体中文</strong></p>
</div>

《LOCKBOX · 末日值班室》是一款第一人称 3D 密室悬疑解谜游戏。你在深夜停电的值班室里醒来，需要在房间里寻找线索、推理出密码、打开储物柜并拿到门禁卡，然后在警报结束前刷卡离开。游戏使用 Godot 4.8 制作，仅提供网页版，建议使用电脑浏览器与鼠标游玩。

## 实机预览

| 自定义加载页 | 值班室内景 |
| --- | --- |
| ![LOCKBOX 加载页，显示标题、进度条和操作说明](docs/screenshots/preview-loading.png) | ![第一人称视角下的昏暗值班室，手电筒照亮前方，画面中可见角色的双手](docs/screenshots/preview-room.png) |

## 游戏特性

- **90 年代值班室氛围** — 写实 3D 场景，包含时代感的储物柜、办公桌、CRT 显示器、荧光灯和磨损的墙面。开局处于断电状态，需要借助手电筒探索。
- **第一人称可见身体** — 建模的双手与手臂，以及低头时可见的身体，让第一人称视角更有代入感。
- **四步逃脱流程** — 寻找线索、在密码面板输入密码、打开储物柜、拿到门禁卡并刷卡离开。
- **逐步升级的压迫感** — 随着进度推进，敲门、灯光闪烁、断电和警报等压迫事件接连出现，并配有 16 个音效。
- **面向浏览器的操作与渲染** — 支持浏览器鼠标锁定（Pointer Lock）及屏幕提示，并通过高分屏（HiDPI）渲染、2x MSAA 和 60 帧上限，在高分辨率屏幕上保持流畅清晰。
- **自定义加载页** — 深色、复古风格的加载页面，在游戏开始前显示下载进度和按键说明。

## 技术栈

| 部分 | 技术 |
| --- | --- |
| 引擎 | Godot 4.8（stable）、Jolt Physics |
| 语言 | GDScript |
| 渲染 | WebGL 2.0（网页版使用 Compatibility 渲染器）、HiDPI、2x MSAA |
| 3D 资产 | Blender 制作，导出为 glTF 2.0（`.glb`），贴图为 PNG 基础色贴图 |
| 音频 | 16 个 WAV 音效 |
| 网页外壳 | 自定义 HTML5 外壳，包含加载页和操作提示 |
| 运行环境 | 支持 WebGL 2.0 的电脑浏览器，配合鼠标 |

## 项目结构

```text
lock-box/
├── project.godot              # Godot 工程配置
├── export_presets.cfg         # 网页导出预设
├── export/
│   └── web_shell.html         # 自定义网页外壳（加载页、按键说明、电脑端提示）
├── scenes/
│   └── main.tscn              # 主场景
├── scripts/
│   ├── main.gd                # 主流程、解谜、压迫事件、结局、鼠标锁定提示
│   ├── player.gd              # 第一人称移动与视角
│   ├── interactable.gd        # 可交互物
│   ├── game_state.gd          # 全局状态（autoload）
│   └── perf_merge_static.gd   # 静态网格合并（autoload）
├── assets/
│   ├── models/                # 房间、角色、第一人称手臂模型（.glb）与贴图
│   ├── audio/                 # 16 个音效（.wav）
│   ├── fonts/                 # 子集化中文字体及其 OFL.txt 许可
│   └── shaders/               # 暗角着色器
├── docs/
│   ├── lockbox-icon.svg       # 项目图标
│   └── screenshots/           # README 中使用的预览截图
├── LICENSE                    # MIT 许可证
├── README.md                  # 英文文档
├── README.zh-CN.md            # 中文文档
└── THIRD_PARTY_LICENSES.md    # 第三方资源许可
```

`*.import` 与 `*.uid` 文件保存了 Godot 的资源导入设置和资源标识，请随工程一并保留。`.godot/` 是导入缓存，不纳入版本库，首次打开工程时由 Godot 自动重新生成。

## 快速开始

### 环境要求

- **Godot 4.8 stable**，本工程使用该版本制作
- **Godot 4.8 导出模板**，仅导出网页版时需要
- **支持 WebGL 2.0 的电脑浏览器**，配合鼠标
- Python 3 或其他静态 HTTP 服务，用于在本地运行导出的网页版

### 1. 克隆仓库

```bash
git clone https://github.com/sylenshi/lock-box.git
cd lock-box
```

### 2. 在 Godot 中打开工程

1. 打开 Godot 项目管理器，选择**导入**。
2. 选中克隆目录下的 `project.godot`。
3. 首次打开时，Godot 会导入资源并生成 `.godot/`。导入完成后，按 **F5** 运行游戏。

### 3. 导出网页版

先安装与 Godot 4.8 对应的导出模板（**编辑器 → 管理导出模板**）。

在编辑器中打开**项目 → 导出…**，选择 **Web** 预设，导出到 `../web/index.html`。

使用命令行时，在仓库根目录执行：

```bash
mkdir -p ../web
godot --headless --path . --export-release "Web" ../web/index.html
```

### 4. 在本地运行

通过 HTTP 提供导出文件：

```bash
cd ../web
python3 -m http.server 8000
```

用电脑浏览器打开 **http://localhost:8000/index.html**，然后点击游戏画面锁定鼠标，即可开始游玩。

不要直接双击 `index.html` 打开。浏览器会阻止通过 `file://` 加载引擎的 `.wasm` 和 `.pck` 文件，因此页面必须通过 HTTP 或 HTTPS 服务访问。

## 操作说明

| 按键 | 功能 |
| --- | --- |
| `W` `A` `S` `D` | 移动 |
| 鼠标 | 转动视角（先点击游戏画面锁定鼠标） |
| `E` / 鼠标左键 | 交互；关闭值班日志、寻人启事或密码面板 |
| `F` | 开关手电筒 |
| `1`–`5` | 选择道具 |
| `0`–`9`、`Backspace`、`Enter` | 在密码面板输入、删除和确认数字 |
| `Shift` | 加速 |
| `Esc` | 释放鼠标（再点击游戏画面可重新锁定） |
| `R` | 结局后重新开始 |

建议使用电脑浏览器与鼠标游玩。

## 部署与验证

- **静态托管** — 将导出的文件（`index.html`、`index.js`、`index.wasm`、`index.pck` 以及图标和音频 worklet 文件）上传到任意静态网站托管服务即可。网页版未启用线程，因此不需要跨域隔离响应头。
- **仅支持 HTTP/HTTPS** — 游戏必须通过 HTTP 或 HTTPS 访问，无法从 `file://` 运行。
- **开启压缩** — 建议在服务器上启用 gzip 或 Brotli。导出文件原始大小约 35.8 MiB，其中大部分是 `index.wasm`；压缩后实际传输大小约为 14.1 MiB。
- **快速检查** — 打开页面，等待加载完成，点击游戏画面。鼠标应被锁定，视角随鼠标转动。按 `Esc` 释放鼠标，再点击画面可重新锁定。浏览器开发者控制台中不应出现报错。

## 开源许可证

《LOCKBOX · 末日值班室》采用 [MIT 许可证](LICENSE)。

游戏内中文字体 `assets/fonts/NotoSansCJKsc-Bold-subset.otf` 是 Google / Adobe 的 Noto Sans CJK SC Bold 的子集，按 SIL Open Font License 1.1 分发。详见 [`assets/fonts/OFL.txt`](assets/fonts/OFL.txt) 和 [`THIRD_PARTY_LICENSES.md`](THIRD_PARTY_LICENSES.md)。
