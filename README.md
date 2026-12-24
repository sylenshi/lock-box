<div align="center">
  <img src="./docs/lockbox-icon.svg" width="112" alt="LOCKBOX logo" />

  <h1>LOCKBOX</h1>

  <p><strong>A first-person 3D escape-room mystery set in a 1990s night-shift duty room, playable in the browser.</strong></p>

  <p>
    <img src="https://img.shields.io/badge/version-1.0.0-2563EB" alt="Version 1.0.0" />
    <a href="./LICENSE"><img src="https://img.shields.io/badge/license-MIT-16A34A" alt="License: MIT" /></a>
    <img src="https://img.shields.io/badge/Godot-4.8-478CBF?logo=godotengine&logoColor=white" alt="Godot 4.8" />
    <img src="https://img.shields.io/badge/WebGL-2.0-990000?logo=webgl&logoColor=white" alt="WebGL 2.0" />
    <img src="https://img.shields.io/badge/GDScript-355570?logo=godotengine&logoColor=white" alt="GDScript" />
  </p>

  <p><strong>v1.0.0</strong> · Released on 2026-12-24</p>
  <p><strong>English</strong> · <a href="./README.zh-CN.md">简体中文</a></p>
</div>

LOCKBOX (末班值班室, "The Last Night Shift") is a first-person 3D escape-room mystery. You wake up in a power-cut duty room late at night and have to search the room for clues, work out the codes, unlock the locker, and pick up the access card. Then you swipe your way out before the alarm runs out. The game is built with Godot 4.8 and ships as a web build only. It plays in a desktop browser with a mouse.

## Screenshots

| Custom loading screen | Inside the duty room |
| --- | --- |
| ![LOCKBOX loading screen with the title, progress bar, and controls](docs/screenshots/preview-loading.png) | ![First-person view of the dark duty room, lit by a flashlight, with the player's hands visible](docs/screenshots/preview-room.png) |

## Features

- **1990s duty-room atmosphere** — a realistic 3D room with period lockers, a desk, a CRT monitor, fluorescent lights, and worn surfaces. It starts in a blackout, and you explore it by flashlight.
- **Visible first-person body** — modeled hands and arms, plus a visible body when you look down, keep the first-person view grounded.
- **Four-step escape loop** — find the clues, enter the codes on the keypads, unlock the locker, and pick up the access card to swipe out.
- **Escalating tension** — oppressive events build as you progress, with knocks, flickering lights, blackouts, and alarms, backed by 16 sound effects.
- **Browser-ready controls and rendering** — Pointer Lock mouse look with on-screen prompts, HiDPI rendering, 2x MSAA, and a 60 FPS cap for smooth play on high-resolution displays.
- **Custom loading screen** — a dark, period-styled loading page that shows download progress and the key controls before the game starts.

## Tech Stack

| Area | Technology |
| --- | --- |
| Engine | Godot 4.8 (stable), Jolt Physics |
| Language | GDScript |
| Rendering | WebGL 2.0 (Compatibility renderer in the web build), HiDPI, 2x MSAA |
| 3D assets | Blender, exported as glTF 2.0 (`.glb`) with PNG albedo textures |
| Audio | 16 WAV sound effects |
| Web shell | Custom HTML5 shell with the loading screen and control hints |
| Target | Desktop web browsers with WebGL 2.0 and a mouse |

## Project Structure

```text
lock-box/
├── project.godot              # Godot project settings
├── export_presets.cfg         # Web export preset
├── export/
│   └── web_shell.html         # Custom web shell (loading screen, controls, desktop notice)
├── scenes/
│   └── main.tscn              # Main scene
├── scripts/
│   ├── main.gd                # Game flow, puzzles, tension events, endings, Pointer Lock prompt
│   ├── player.gd              # First-person movement and camera
│   ├── interactable.gd        # Interactable objects
│   ├── game_state.gd          # Global game state (autoload)
│   └── perf_merge_static.gd   # Static mesh merging (autoload)
├── assets/
│   ├── models/                # Room, character, and first-person arm models (.glb) with textures
│   ├── audio/                 # 16 sound effects (.wav)
│   ├── fonts/                 # Subset Chinese font and its OFL.txt license
│   └── shaders/               # Vignette shader
├── docs/
│   ├── lockbox-icon.svg       # Project icon
│   └── screenshots/           # Preview screenshots used in the README
├── LICENSE                    # MIT License
├── README.md                  # English documentation
├── README.zh-CN.md            # Chinese documentation
└── THIRD_PARTY_LICENSES.md    # Third-party asset licenses
```

The `*.import` and `*.uid` files store Godot's resource import settings and resource IDs, so keep them with the project. The `.godot/` folder is an import cache. It is not committed, and Godot regenerates it the first time you open the project.

## Getting Started

### Prerequisites

- **Godot 4.8 stable**, the version used to build this project
- **Godot 4.8 export templates**, needed only to export the web build
- **A desktop browser with WebGL 2.0 support** and a mouse
- Python 3, or any other static HTTP server, to run the exported build locally

### 1. Clone the repository

```bash
git clone https://github.com/sylenshi/lock-box.git
cd lock-box
```

### 2. Open the project in Godot

1. Open the Godot Project Manager and choose **Import**.
2. Select `project.godot` in the cloned directory.
3. On the first open, Godot imports the assets and creates `.godot/`. When the import finishes, press **F5** to run the game.

### 3. Export the web build

Install the export templates that match Godot 4.8 (**Editor → Manage Export Templates**).

In the editor, open **Project → Export…**, select the **Web** preset, and export to `../web/index.html`.

From the command line, run this from the repository root:

```bash
mkdir -p ../web
godot --headless --path . --export-release "Web" ../web/index.html
```

### 4. Run the build locally

Serve the export over HTTP:

```bash
cd ../web
python3 -m http.server 8000
```

Open **http://localhost:8000/index.html** in a desktop browser, then click the game view to lock the mouse and start playing.

Do not open `index.html` directly by double-clicking it. Browsers block the engine's `.wasm` and `.pck` files from loading over `file://`, so the page needs an HTTP or HTTPS server.

## Controls

| Input | Action |
| --- | --- |
| `W` `A` `S` `D` | Move |
| Mouse | Look around (click the game view first to lock the mouse) |
| `E` / Left mouse button | Interact; close the duty log, missing-person notice, or keypad |
| `F` | Toggle the flashlight |
| `1`–`5` | Select an inventory item |
| `0`–`9`, `Backspace`, `Enter` | Enter, delete, and confirm digits on a keypad |
| `Shift` | Sprint |
| `Esc` | Release the mouse (click the game view again to lock it) |
| `R` | Restart after an ending |

A desktop browser and a mouse are recommended.

## Deployment and Verification

- **Static hosting** — upload the exported files (`index.html`, `index.js`, `index.wasm`, `index.pck`, and the icon and audio worklet files) to any static web host. The build does not use threads, so it does not need cross-origin isolation headers.
- **HTTP/HTTPS only** — the game must be served over HTTP or HTTPS. It does not run from `file://`.
- **Compression** — enable gzip or Brotli on the host. The raw export is about 35.8 MiB, mostly `index.wasm`, and compression brings the transferred size down to about 14.1 MiB.
- **Quick check** — open the page, wait for the loading screen to finish, and click the game view. The mouse should lock and the view should follow it. Press `Esc` to release the mouse, then click again to lock it. The browser developer console should show no errors.

## License

LOCKBOX is available under the [MIT License](LICENSE).

The in-game Chinese font, `assets/fonts/NotoSansCJKsc-Bold-subset.otf`, is a subset of Noto Sans CJK SC Bold by Google / Adobe. It is distributed under the SIL Open Font License 1.1. See [`assets/fonts/OFL.txt`](assets/fonts/OFL.txt) and [`THIRD_PARTY_LICENSES.md`](THIRD_PARTY_LICENSES.md) for details.
