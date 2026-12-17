# zerone's NixOS Configuration

<div align="center">
  <img src="pleamar-shell.gif" alt="Pleamar Shell preview" width="720"/>
  <br/>
  <em>niri + Pleamar Shell + Zen Browser</em>
</div>

<br/>

|                     |                                                                                                                       |
| ------------------- | --------------------------------------------------------------------------------------------------------------------- |
| **Window Manager**  | [niri](https://github.com/YaLTeR/niri) (custom `obmutescences/niri` `window-picker` fork, `niri-unstable`) — scrollable-tiling Wayland compositor with blur / liquid-glass / 3D workspace switch |
| **Desktop Shell**   | [Pleamar Shell](https://github.com/obmutescences/pleamar-shell) — animated Wayland shell for niri, built on [Pleamar](https://github.com/k4ditano/pleamar) (`notches` layout) |
| **Terminal Shell**  | Zsh + [oh-my-posh](https://ohmyposh.dev) (`the-unnamed.omp.json`) + zoxide / fzf / eza / bat / atuin                    |
| **Browser**         | [Zen Browser](https://zen-browser.app/) (Firefox-based, Wayland-native) with SINE mods; Chrome and Firefox as fallbacks |
| **Code Editor**     | [Neovim](https://neovim.io/) 0.12.7 (nixpkgs) + [Neovide](https://neovide.dev/) (custom fork, GUI); VS Code installed |
| **Terminal**        | Kitty (primary, custom shaders + dynamic theme) / Ghostty / Alacritty                                                 |
| **Display Manager** | SDDM (Wayland) + [qylock](https://github.com/Darkkal44/qylock) `forest` theme; Noctalia Greeter is commented out        |
| **Lockscreen**      | Pleamar lock scene (`pleamar-ipc lock`); qylock is only used as the SDDM theme                                         |
| **Launcher**        | [Look](https://github.com/kunkka19xx/look) (`lookapp`) + Pleamar picker; wofi remains for legacy scripts, tofi unused   |
| **File Manager**    | Nautilus (default directory handler) / [Loaf](https://github.com/m-uvex/loaf-fm) (portal + `Mod+E`) / Yazi (TUI: `ya`) / Thunar |
| **PDF Reader**      | Zathura                                                                                                               |
| **Image Viewer**    | qimgv (webp/gif open in Zen Browser)                                                                                    |
| **Clipboard**       | Clipferry (X11 <-> Wayland bridge) + cliphist + wl-clipboard                                                           |
| **Input Method**    | Fcitx5 + Rime (Rime Ice + flypy 小鹤双拼) + dynamically generated `noctalia` theme                                      |
| **Keyboard Sound**  | Keyboard Dances (active, `default` profile); Bucklespring kept as legacy                                              |
| **Network**         | Dae (eBPF proxy routing) + NetworkManager                                                                             |
| **Theme System**    | Custom GTK/Qt theme + Pleamar wallpaper palette watcher; Stylix and DMS/matugen pipelines are inactive                |

<br/>

## 🧩 Software Stack

### Desktop Environment

| Component           | Software                                                                    | Notes                                                                                                                 |
| ------------------- | --------------------------------------------------------------------------- | --------------------------------------------------------------------------------------------------------------------- |
| **Compositor / WM** | [niri](https://github.com/obmutescences/niri) (`niri-unstable` overlay)     | Runs with a custom fork (`window-picker` branch) exposing blur, liquid-glass layer rules, sounds and 3D workspace switching. |
| **Shell**           | [Pleamar Shell](https://github.com/obmutescences/pleamar-shell)             | `notches` layout: continuous glass frame, top-center clock, music-reactive bands (cava), drawers, notifications, settings and integrated launcher. Runs as the `pleamar-shell.service` user service. |
| **Lockscreen**      | Pleamar lock scene                                                          | Bound to `Mod+L` and started by swayidle after 600s idle. `qylock-lock` is installed but not used as the session locker. |
| **Idle / DPMS**     | swayidle + niri                                                             | 600s -> `pleamar-ipc lock`; 2700s -> `niri msg action power-off-monitors`; resume turns monitors back on.            |
| **Launcher**        | [Look](https://github.com/kunkka19xx/look) (`lookapp`) + Pleamar picker     | Look handles `Mod+Space`, `Alt+P` clipboard and is the configured `text_editor`/`terminal`/`file_manager` hub. Pleamar IPC handles `Mod+S` picker and the center panel (`Alt` release). |
| **Notifications**   | Pleamar Shell + `notif` script                                              | Pleamar owns desktop notifications and the notification center; `notif` wraps `notify-send` with replace-by-id behavior. |
| **Display Manager** | SDDM (Wayland) + qylock `forest` theme                                      | SDDM launches `niri-session`. `programs.noctalia-greeter` is present in config comments but disabled.                 |
| **Wallpaper**       | Pleamar + skwd-wall                                                         | Shader transitions and palette sampling from the current wallpaper (`~/.config/pleamar-shell/palette.json`). swww scripts remain in the repo but swww is not installed. |
| **Screenshot**      | Flameshot (`services.flameshot`, wlr support)                               | `Mod+Ctrl+P` opens Flameshot; `Mod+P` runs `screenshot-pin` (flameshot gui -r -> wl-copy).                             |
| **Clipboard**       | Clipferry + cliphist + wl-clipboard                                         | Clipferry bridges X11 and Wayland clipboards; `wl-paste --watch cliphist store` runs at startup; Look exposes clipboard history. |
| **Input / Pointer** | Mouseless + wl-kbptr + wlrctl                                               | Mouseless runs as a root systemd service; `Mod+K` starts wl-kbptr; `Mod+J`/`Mod+U` scroll with wlrctl.                |
| **Keyboard Sound**  | Keyboard Dances                                                             | Rust/libinput user service (`keyboard-dances.service`), `default` profile, volume 1.0 / sample-rate 1.0.              |
| **File Picker**     | Loaf (`xdg-desktop-portal` FileChooser backend)                              | `Mod+E` launches `loaf`; `inode/directory` defaults to Nautilus.                                                       |
| **Bluetooth**       | Blueman + BlueZ                                                             | `services.blueman.enable = true`, `ControllerMode = "bredr"`, auto-enable on boot.                                     |
| **Power / Misc**    | power-profiles-daemon, upower, udisks2, udiskie, polkit                      | udiskie auto-mounts removable drives; `nsticky` runs at startup for sticky windows.                                     |

### Applications

| Category           | Software                                                      | Notes                                                                     |
| ------------------ | ------------------------------------------------------------- | ------------------------------------------------------------------------- |
| **Browser**        | [Zen Browser](https://zen-browser.app/)                        | Primary browser, SINE mods managed via Home Manager; profile under `~/.zen`. Default for http/https/html. |
|                    | Google Chrome                                                 | Secondary browser.                                                        |
|                    | Firefox                                                       | Fallback browser.                                                         |
| **Code Editor**    | [Neovim](https://neovim.io/) 0.12.7 (nixpkgs)                 | Primary editor; config lives in `~/.config/nvim` (separate git repo, not managed here). |
|                    | [Neovide](https://neovide.dev/) (custom fork)                 | GUI client; `Mod+N` runs `start-neovide`; installed through the `neovide` flake overlay. |
|                    | VS Code                                                       | Installed as a secondary GUI editor.                                      |
| **Terminal**       | [Kitty](https://sw.kovidgoyal.net/kitty/)                     | Primary terminal (`Mod+Return`), custom shader `smooth-cursor-fireworks`, dynamic theme, `icat`/`ssh` kitten aliases. |
|                    | Ghostty                                                       | Installed fallback; current config is manually kept at `~/.config/ghostty/config`. |
|                    | Alacritty                                                     | Installed fallback; imports `~/.config/alacritty/dank-theme.toml`.        |
| **File Manager**   | Nautilus                                                      | Default handler for `inode/directory` and `application/x-directory`.      |
|                    | [Loaf](https://github.com/m-uvex/loaf-fm)                     | Portal FileChooser backend and `Mod+E` file manager.                      |
|                    | [Yazi](https://yazi-rs.github.io/)                            | Terminal file manager with `ya` wrapper, zsh integration and custom keymap/theme. |
|                    | Thunar                                                        | Installed with xfconf/tumbler plugins; not the default directory handler. |
| **PDF**            | Zathura                                                       | Default PDF handler (mupdf plugin desktop entry), vim-style keys.         |
| **Image Viewer**   | qimgv                                                         | Default for jpeg/png/svg/bmp/tiff; webp/gif are routed to Zen Browser.    |
| **Media**          | VLC / MPV                                                     | Video/audio playback.                                                      |
| **Chat**           | WeChat / Telegram / Feishu / Discord                          | All installed system-wide; WeChat has dedicated workspace rules in niri.  |
| **Office**         | LibreOffice                                                   | Installed system-wide.                                                     |
| **Recording**      | OBS Studio / wf-recorder / ffmpeg                             | Screen recording and mp4 compression.                                      |
| **System Monitor** | btop + Pleamar sysmon                                         | btop uses the dynamically generated `noctalia` theme; Pleamar has a built-in `pleamar-sysmon --lite --gpu --net` helper. |
| **Git GUI**        | lazygit                                                       | Installed and themed; `git` uses delta for diffs.                         |
| **Shell Search**   | atuin                                                         | Shell history with compact TUI; zsh integration enabled.                  |
| **Font Viewer**    | nerdfont-fzf                                                  | Browse Nerd Font glyphs via fzf and copy to clipboard.                     |
| **Calendar**       | ccal                                                          | Chinese calendar viewer (`inputs.ccal`).                                   |
| **Download / Net** | xh, gping, dua, curl, wget                                    | CLI HTTP client, ping replacement, disk usage TUI.                         |
| **Proxy**          | Dae                                                           | eBPF transparent proxy; config routes through a local Clash SOCKS5 endpoint at `127.0.0.1:7890`. |

### Shell (Zsh)

| Plugin / Feature            | Purpose / Notes                                                      |
| --------------------------- | -------------------------------------------------------------------- |
| **oh-my-posh**              | Prompt from `home/programs/shell/the-unnamed.omp.json` (path, git, project, node/npm/python/go/rust segments). |
| **zoxide**                  | Smart `cd`; `cd` and `z` are aliased to zoxide.                       |
| **eza**                     | `ls` and `tree` replacements with icons.                             |
| **fzf**                     | Fuzzy finder with custom colors and zsh integration.                 |
| **bat**                     | `cat` replacement with the Dracula theme (`cat = bat --theme=dracula`). |
| **ripgrep**                 | Fast grep replacement (`rg`).                                         |
| **atuin**                   | Shell history search/sync, zsh integration.                          |
| **tldr**                    | Community-driven man page examples.                                  |
| **sesh**                    | Session helper binary (no tmux/zellij currently installed).          |
| **zsh-autosuggestions**     | History-based inline suggestions.                                    |
| **zsh-syntax-highlighting** | Real-time syntax coloring using the terminal ANSI palette.           |

Useful aliases: `v`/`vi`/`vim` -> `nvim`, `cat` -> `bat --theme=dracula`, `du` -> `dua i`, `ping` -> `gping`, `icat`/`ssh` -> Kitty kittens, `gs`/`gaa`/`gcm`/`gp`/`gd` git shortcuts, `cnf` -> CD to this repo, `nbs` -> `sudo nixos-rebuild boot -L --flake ~/.config/nixos#zerone-company --show-trace`.

### Input Method (Fcitx5)

| Component                  | Purpose / Notes                                                                 |
| -------------------------- | ------------------------------------------------------------------------------- |
| **Fcitx5**                 | Input method framework; Wayland frontend enabled; launched by niri at startup.  |
| **Rime** (`fcitx5-rime`)   | Rime Ice (雾凇拼音) + 小鹤双拼 (`double_pinyin_flypy`), Wanxiang LTS grammar, full pinyin remains selectable. |
| **Dynamic theme**          | `classicui` uses the `noctalia` theme, regenerated from the Pleamar palette (`pleamar_reload_all.py` writes PNGs + `theme.conf`). |
| **Fluent addon**           | `fcitx5-fluent` installed, but the active UI theme is the generated `noctalia` theme. |

### Network & Audio

| Component          | Purpose / Notes                                                                                      |
| ------------------ | ---------------------------------------------------------------------------------------------------- |
| **Dae**            | eBPF transparent proxy with `v2ray-geoip` + `v2ray-domain-list-community`; upstream is local Clash SOCKS5 (`127.0.0.1:7890`). |
| **NetworkManager** | Network management; Wi-Fi / DHCP on the desktop, static `192.168.1.100/24` on `enp37s0` for `sy-company`. |
| **PipeWire**       | Audio server with WirePlumber; 48 kHz, 128/256 quantum low-latency setup.                            |
| **Bluetooth audio**| AAC + SBC-XQ A2DP codecs, 48 kHz fixed rate, headset auto-switch disabled.                          |
| **ALSA fix**       | WirePlumber rule forces standard HDA ALSA mode on the AMD ALC897 card to fix headphone jack detection and channel mapping. |

### Theme System

| Component                | Purpose / Notes                                                                                       |
| ------------------------ | ----------------------------------------------------------------------------------------------------- |
| **Static GTK/Qt theme**  | GTK: Catppuccin Frappe Blue (`catppuccin-frappe-blue-standard`), Fluent icons, Bibata Modern Classic cursor, Comic Code 11pt; Qt via `gtk4`/`qt6ct`. |
| **Pleamar palette watcher** | `pleamar-color-watch.service` watches `~/.config/pleamar-shell/palette.json` and runs `pleamar_reload_all.py --all`, refreshing Kitty, `omp` AI agent theme, Fcitx5, Look, Telegram, niri window/animation colors, btop, fastfetch, GTK, KDE and Qt color outputs. |
| **Theme outputs naming** | Generated files keep legacy `noctalia` names (`noctalia.css`, `noctalia.json`, Fcitx5 theme `noctalia`) for compatibility. |
| **Legacy only**          | Stylix (`themes/stylix/2025.nix`, `enable = false`, not imported), matugen (`home/programs/matugen/config.toml`, not in the active pipeline), DMS matugen settings, iNiR color scripts. |

### Development & CLI

| Tool / Runtime       | Purpose / Notes                                                                 |
| -------------------- | ------------------------------------------------------------------------------- |
| **Python 3.14**      | `python314`, pip, IPython, pylatexenc.                                          |
| **uv**               | Fast Python package/project manager.                                            |
| **Node.js + pnpm + bun** | JavaScript runtime and package managers.                                   |
| **Go 1.27**          | `go_1_27`; `$HOME/go/bin` is added to `PATH`.                                   |
| **Rust**             | `rustup` + cargo from `$HOME/.cargo/bin`; `rust-overlay` available in flake.    |
| **Just**             | Command runner.                                                                 |
| **Protobuf**         | Protocol Buffers compiler (both hosts; company pkg also lists it explicitly).   |
| **SQL tooling**      | `sqlit-tui` patched with `pymysql` for MySQL/MariaDB, `mydumper`, `oxker` for Docker. |
| **Docker**           | Docker daemon enabled; `docker-proxy` and containers run on the work machine.   |
| **Neovim tooling**   | `tree-sitter`, `prettierd`, `stylua`, `lldb_20` installed system-wide.          |
| **Messaging / AI CLI (local, not flake-managed)** | `omp`, `dsh`, `hermes` (+ `hermes-gateway.service`), `agy`, `opencode`, `codex`, `claude` live under `~/.local/bin`; `omp` uses `~/.omp` and its theme is updated by the Pleamar watcher. |
| **Host extras**      | `home-desktop`: Ollama. `sy-company`: Android Studio, `amdgpu_top`, protobuf.   |

### Daily CLI workflow (based on current zsh history)

Most frequently used commands on the work machine: `nvim`, `nix`, `git` (`gs`/`gaa`/`gcm`/`gp`/`gd`), `niri` (including local build runs), `dsh`, `omp`, `kitty`, `hermes`, `btop`, `neovide`, `pnpm`, `nh`, `pleamar-ipc`, `lookapp`, `just`, `xh`, `docker`, `go`, `just`, `uv`, `wechat`, `opencode`, `codex`, `ccal`, `nautilus`, `loaf`, `ya`, `sqlit`, `mydumper`, `zathura`, `qimgv`.

Local/non-declarative notes:

- Neovim config: `~/.config/nvim` (separate git repo).
- Local binaries in `~/.local/bin`: `pleamar-ipc`, `omp`, `dsh`, `hermes`, `agy`, etc.
- XFLASH AppImage is launched from `~/projects/soft/start-xflash.sh` via niri startup.
- `~/.config/niri`, `~/.config/kitty/pleamar_*.py`, `~/.config/ghostty/config`, `~/.look/config` and `~/.config/pleamar-shell/config.json` are currently maintained outside the Home Manager file symlinks (repo copies are reference snapshots).

---

## 🖥️ Hosts

### home-desktop (`zerone-home`)

- **Main desktop**: AMD CPU platform + NVIDIA RTX 4070 Ti Super (Ada, open kernel modules).
- Imports `nixos/nvidia.nix` + `hosts/home-desktop/nvidia-tuning.nix`: NVIDIA persistence daemon, forced minimum SM/memory clocks (1500 MHz / 5001 MHz), niri Wayland free-buffer-pool profile.
- Extra system package: `ollama`.
- Full desktop environment with Pleamar Shell and all theming services.

### sy-company (`zerone-company`)

- **Work machine**: AMD GPU via `nixos/amd.nix` (`amdgpu`, Mesa, 32-bit graphics, uinput enabled).
- Static networking in `net.nix`: `enp37s0` = `192.168.1.100/24`, gateway `192.168.1.1`, DNS `8.8.8.8` / `1.1.1.1`, NetworkManager does not manage that interface.
- Extra packages: Android Studio, `amdgpu_top`, `protobuf`.
- RustDesk service files exist under `home/system/rustdesk/` but are currently commented out / not imported.

---

## 📁 Directory Structure

```
~/.config/nixos/
├── core/
│   ├── nixos.nix              # System imports: audio, bluetooth, docker, dae, fonts, home-manager,
│   │                          # nix, network-manager, programs, quickshell, systemd-boot, timezone,
│   │                          # users, utils, variables-config, xdg-portal, niri
│   ├── home.nix               # Home imports: kitty, shell, git, thunar, lazygit, flameshot, neovide,
│   │                          # atuin, alacritty, yazi, bat, wl-kbptr, ghostty, dms (disabled),
│   │                          # keyboard-dances, clipferry, zen, scripts, wofi, zathura, udiskie,
│   │                          # fctix5, mime, gtk
│   └── fhs.nix                # FHS compatibility (disabled)
│
├── nixos/                     # System-level NixOS modules
│   ├── amd.nix                #   AMD GPU configuration (used by sy-company)
│   ├── audio.nix              #   PipeWire + WirePlumber (low-latency, Bluetooth codecs, ALC897 HDA fix)
│   ├── auto-upgrade.nix       #   Auto-upgrade (disabled)
│   ├── bluetooth.nix          #   Bluetooth service + Blueman
│   ├── docker.nix             #   Docker daemon
│   ├── fonts.nix              #   Font packages + fontconfig defaults (Comic Code)
│   ├── home-manager.nix       #   Home-manager integration
│   ├── network-manager.nix    #   NetworkManager
│   ├── nix.nix                #   Nix daemon settings (flakes, GC weekly, caches, trusted users)
│   ├── nvidia.nix             #   NVIDIA GPU configuration (used by home-desktop)
│   ├── programs.nix           #   Global programs: niri, SDDM, qylock, Pleamar Shell, mouseless,
│   │                          #   keyboard-dances, clipferry, AppImage, xserver
│   ├── systemd-boot.nix       #   Boot loader (systemd-boot, linux_zen kernel)
│   ├── timezone.nix           #   Timezone / locale
│   ├── tuigreet.nix           #   TUI greetd (unused, SDDM is used)
│   ├── users.nix              #   User accounts (zerone; zsh default shell; groups)
│   ├── utils.nix              #   Utility/system packages (see full list below)
│   ├── variables-config.nix   #   Variables abstraction (var.* module)
│   └── xdg-portal.nix         #   XDG Desktop Portal (gtk/gnome; FileChooser -> Loaf)
│
├── home/
│   ├── programs/
│   │   ├── alacritty/         #   Alacritty terminal
│   │   ├── atuin/             #   Shell history search
│   │   ├── bat/               #   bat (cat with syntax highlighting)
│   │   ├── buckle/            #   Bucklespring legacy keyboard sound (still built in nixos/utils.nix)
│   │   ├── clipferry/         #   X11 <-> Wayland clipboard bridge (systemd user service)
│   │   ├── deps/              #   alure dependency for Bucklespring
│   │   ├── dms/               #   DankMaterialShell config (disabled)
│   │   ├── flameshot/         #   Screenshot tool
│   │   ├── ghostty/           #   Ghostty terminal module + config snapshot
│   │   ├── git/               #   Git configuration + delta
│   │   ├── inir/              #   iNiR config/widgets snapshot (programs.inir disabled)
│   │   ├── keyboard-dances/   #   Rust/libinput keyboard sound (active) + sound profiles
│   │   ├── kitty/             #   Kitty terminal + Pleamar theme watcher scripts
│   │   ├── lazygit/           #   Git TUI
│   │   ├── look/              #   Look launcher config snapshot
│   │   ├── matugen/           #   Matugen config (legacy, not in active pipeline)
│   │   ├── mouseless/         #   Prebuilt mouseless binary + config (root systemd service)
│   │   ├── mydumper/          #   Local mydumper package file (nixpkgs mydumper used in utils.nix)
│   │   ├── neovide/           #   Neovim GUI client
│   │   ├── neovim/            #   Home-manager Neovim module (not imported; nightly overlay referenced)
│   │   ├── noctalia/          #   Noctalia settings snapshot (legacy; shell not running)
│   │   ├── pleamar-shell/     #   Pleamar Shell config snapshot
│   │   ├── quickshell/        #   Quickshell wrapped build (used by qylock)
│   │   ├── shell/             #   Zsh + oh-my-posh + fzf + zoxide + eza + starship (unused)
│   │   ├── thunar/            #   Thunar file manager + xfconf config
│   │   ├── wl-kbptr/          #   Wayland keyboard-driven mouse pointer config
│   │   ├── yazi/              #   Terminal file manager config
│   │   └── zen/               #   Zen Browser + SINE mods
│   │
│   ├── scripts/
│   │   ├── default.nix        #   Script aggregator
│   │   ├── nerdfont-fzf/      #   Nerd Font glyph picker via fzf
│   │   ├── notification/      #   `notif` wrapper around libnotify
│   │   ├── system/            #   menu/powermenu/lock (wofi), start-neovide, keyboard-sound-*,
│   │   │                      #   screenshot-pin, aicommits-en/cn
│   │   └── swww/              #   next/prev/set-wallpaper scripts (legacy; swww not installed)
│   │
│   ├── sources/
│   │   ├── fonts/             #   Extra custom fonts (Lotion, Monofur, NaiLanYun, fonts.conf)
│   │   ├── keybord-sound/     #   Keyboard sound samples for legacy Bucklespring scripts
│   │   ├── omp-noctalia.json  #   Theme reference for the omp AI agent
│   │   ├── 10-lowlatency.conf, 51-bluez-codec.conf, bluetooth-lowlatency.conf
│   │   │                      #   Legacy audio snippets (current settings live in nixos/audio.nix)
│   │
│   └── system/
│       ├── dae/               #   Dae proxy routing service + config.dae
│       ├── fctix5/            #   Fcitx5 + Rime (rime_ice + flypy), classicui, dynamic theme generator
│       ├── mime/              #   MIME associations (nvim-kitty for text, Zen for web, qimgv for images,
│       │                      #   Nautilus for directories, Zathura for PDF)
│       ├── niri/              #   niri config files, animations, sounds, dunst config (unused)
│       ├── rustdesk/          #   RustDesk DRM/KMS package + service module (currently disabled)
│       ├── udiskie/           #   Auto-mount USB drives
│       ├── wofi/              #   Wofi launcher (legacy; used by scripts)
│       └── zathura/           #   Zathura PDF reader
│       (legacy/unimported: hyprland/, hyprlock/, waybar/, tofi/)
│
├── hosts/
│   ├── home-desktop/          #   Main desktop: AMD CPU + NVIDIA RTX 4070 Ti Super, user "zerone"
│   │   ├── configuration.nix  #     System config
│   │   ├── home.nix           #     Home-manager config
│   │   ├── hardware-configuration.nix
│   │   ├── nvidia-tuning.nix  #     NVIDIA open modules + clock lock + niri buffer pool
│   │   ├── variables.nix      #     Host variables (hostname, theme, git config, locale)
│   │   └── pkg.nix            #     Extra packages (ollama)
│   │
│   └── sy-company/            #   Work machine: AMD GPU, static IP, Android Studio
│       ├── configuration.nix
│       ├── home.nix
│       ├── hardware-configuration.nix
│       ├── net.nix            #     Static IP 192.168.1.100/24 on enp37s0
│       ├── variables.nix
│       └── pkg.nix            #     android-studio, amdgpu_top, protobuf
│
├── themes/
│   ├── gtk.nix                #   Active GTK/Qt theme, icons, cursor, font
│   ├── stylix/2025.nix        #   Stylix config (disabled and not imported)
│   └── var/2025.nix           #   Theme variables (rounding, gaps, opacity, font, bar)
│
├── flake.nix                  # Flake inputs & outputs (niri, zen-browser, pleamar-shell, look,
│                              # loaf, ccal, keyboard-dances, qylock, quickshell, noctalia/inir/dms legacy)
├── flake.lock                 # Locked flake inputs
├── pleamar-shell.gif          # Preview: Pleamar Shell showcase GIF
├── fastfetch.png              # Legacy preview screenshot
├── browser.png                # Legacy preview screenshot
├── LICENSE                    # MIT License
└── README.md                  # This file
```

### Legacy / inactive components

| Component | Status |
| --------- | ------ |
| Noctalia v5 shell | Replaced by Pleamar Shell; only `home/programs/noctalia/settings.toml` and `noctalia` flake input remain. Generated theme files keep legacy `noctalia` names. |
| DankMaterialShell (DMS) | `home/programs/dms` imported with `enable = false`. |
| iNiR | `inputs.inir` and `programs.inir` exist, but `programs.inir.enable = false`; config/widgets remain in `home/programs/inir`. |
| Hyprland / Hyprlock / Waybar | Configs remain in the repo, but are not imported in `core/home.nix`; niri + Pleamar Shell are active. |
| tofi | Module file exists, not imported. |
| swww | Scripts are imported but `swww` package is commented out; wallpaper is handled by Pleamar/skwd. |
| Stylix | `themes/stylix/2025.nix` has `stylix.enable = false` and is not imported. |
| matugen | Installed and configured, but not invoked by the active theme pipeline. |
| Starship | `home/programs/shell/starship.nix` exists, not imported; oh-my-posh is the active prompt. |
| Neovim HM module | `home/programs/neovim` not imported; references `neovim-nightly-overlay` which is commented out in `flake.nix`. Neovim comes from nixpkgs. |
| RustDesk | `home/system/rustdesk/` not imported in `core/nixos.nix`; service commented in `hosts/sy-company/configuration.nix`. |
| Noctalia Greeter | Module referenced in `nixos/programs.nix` comments, not enabled. SDDM + qylock theme active. |

---

## 🛠️ Useful Commands

```sh
# Rebuild the work machine (daily command)
nh os switch ~/.config/nixos#zerone-company --show-trace

# Rebuild the main desktop
sudo nixos-rebuild switch --flake ~/.config/nixos#zerone-home

# Alias on the work machine: boot into zerone-company with build logs
nbs

# Enter this repo
cnf

# Pleamar shell IPC
pleamar-ipc center          # toggle center panel
pleamar-ipc picker          # app/file/window picker
pleamar-ipc lock            # lock screen
pleamar-ipc wallpaper next  # switch wallpaper
pleamar-ipc wallpaper prev
pleamar-ipc settings        # open settings

# Refresh colours/themes from the current Pleamar palette
python3 ~/.config/kitty/pleamar_reload_all.py --all

# Look launcher
lookapp
lookapp --toggle

# Fastfetch preview
fastfetch

# Rebuild home-manager only is NOT used: home-manager is embedded in the NixOS flake.
# There is no standalone `home-manager` command in this setup.
```

---

## 📜 License

MIT — originally forked from [Nixy](https://github.com/anotherhadi/nixy), extensively customized.
