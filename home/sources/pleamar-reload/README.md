# pleamar-reload 备份 / 恢复说明

`~/.config/kitty/pleamar_reload_all.py`（以及 `pleamar_watch.py`）在新机器上
无参数运行（= `--all`）时，要让 **kitty / omp / pi / fcitx5 / Look / btop /
fastfetch / Telegram / GTK3+4 / KDE / Qt6+5 / niri 颜色 / niri 动画** 全部生效所需的文件。
每个顶层目录对应一个目标，**恢复的目标路径见下方映射表**（由 AI 按表复制）。

`omp-noctalia.json` 是旧备份副本，已被 `omp/noctalia.json` 取代，可删除。

## 文件 → 目标路径 映射表

`~` = 新机器用户主目录（当前是 `/home/zerone`）。

| 备份内路径 | 复制到 |
|---|---|
| `kitty/pleamar_reload_all.py` | `~/.config/kitty/pleamar_reload_all.py` |
| `kitty/pleamar_watch.py` | `~/.config/kitty/pleamar_watch.py` |
| `kitty/theme.conf` | `~/.config/kitty/theme.conf` |
| `kitty/current-theme.conf` | `~/.config/kitty/current-theme.conf`（软链接 `-> theme.conf`） |
| `kitty/pleamar_templates/` | `~/.config/kitty/pleamar_templates/`（整个目录） |
| `palette/palette.json` | `~/.config/pleamar-shell/palette.json` |
| `omp/noctalia.json` | `~/.omp/agent/themes/noctalia.json` |
| `pi/noctalia.json` | `~/.pi/agent/themes/noctalia.json` |
| `look/config` | `~/.look/config` |
| `niri/config.kdl` | `~/.config/niri/config.kdl` |
| `niri/mix.kdl` | `~/.config/niri/mix.kdl` |
| `niri/noctalia.kdl` | `~/.config/niri/noctalia.kdl` |
| `niri/current_animation_index` | `~/.config/niri/current_animation_index` |
| `niri/animations_config/` | `~/.config/niri/animations_config/`（20 个 kdl） |
| `btop/btop.conf` | `~/.config/btop/btop.conf` |
| `btop/noctalia.theme` | `~/.config/btop/themes/noctalia.theme` |
| `fastfetch/config.jsonc` | `~/.config/fastfetch/config.jsonc` |
| `fastfetch/noctalia.jsonc` | `~/.config/fastfetch/themes/noctalia.jsonc` |
| `telegram/noctalia.tdesktop-theme` | `~/.config/telegram-desktop/themes/noctalia.tdesktop-theme` |
| `noctalia-community-templates/fastfetch/fastfetch-colors.jsonc` | `~/.local/state/noctalia/community-templates/fastfetch/fastfetch-colors.jsonc` |
| `noctalia-community-templates/telegram/telegram.tdesktop-theme` | `~/.local/state/noctalia/community-templates/telegram/telegram.tdesktop-theme` |
| `gtk-3.0/gtk.css`、`gtk-3.0/noctalia.css` | `~/.config/gtk-3.0/` |
| `gtk-4.0/gtk.css`、`gtk-4.0/noctalia.css` | `~/.config/gtk-4.0/` |
| `kde/noctalia.colors` | `~/.local/share/color-schemes/noctalia.colors` |
| `qt/qt6ct/qt6ct.conf` | `~/.config/qt6ct/qt6ct.conf` |
| `qt/qt6ct/noctalia.conf` | `~/.config/qt6ct/colors/noctalia.conf` |
| `qt/qt5ct/qt5ct.conf` | `~/.config/qt5ct/qt5ct.conf` |
| `qt/qt5ct/noctalia.conf` | `~/.config/qt5ct/colors/noctalia.conf` |
| `fcitx5/classicui.conf` | `~/.config/fcitx5/conf/classicui.conf` |
| `fcitx5/fcitx5-theme/noctalia/` | `~/.local/share/fcitx5/themes/noctalia/`（整个目录） |
| `systemd/pleamar-color-watch.service` | 可选：`~/.config/systemd/user/pleamar-color-watch.service` |

## 恢复步骤

1. 按上表把文件复制到目标路径；目录保持完整（`kitty/pleamar_templates/`、
   `niri/animations_config/`、`fcitx5/fcitx5-theme/noctalia/`）。
2. 确认 `~/.config/kitty/current-theme.conf -> theme.conf` 是软链接。
3. 若新机器用户名不是 `zerone`，改 `~/.config/qt6ct/qt6ct.conf` 和
   `~/.config/qt5ct/qt5ct.conf` 中 `color_scheme_path` 的绝对路径。
4. 确认 kitty 的 `~/.config/kitty/kitty.conf` 含 `include current-theme.conf`
   （NixOS home-manager `home/programs/kitty/default.nix:54` 已生成）。
5. 确认 GTK：`~/.config/gtk-3.0/gtk.css`、`~/.config/gtk-4.0/gtk.css` 第一行为
   `@import url("noctalia.css");`（备份里已带；NixOS `home/system/gtk/default.nix:48,51` 也会生成）。
6. 确认 fcitx5：`~/.config/fcitx5/conf/classicui.conf` 含
   `Theme=noctalia`、`DarkTheme=noctalia`（备份里已带）。
7. 确认命令存在：`python3`、`pkill`、`fcitx5-remote`、`gdbus`（或 `busctl`/`qdbus`）、
   `lookapp`、`niri`、`plasma-apply-colorscheme`（缺了对应目标只写文件不 reload）。
8. 验证 palette 可解析：
   ```sh
   python3 ~/.config/kitty/pleamar_reload_all.py --print
   ```
9. 应用全部目标：
   ```sh
   python3 ~/.config/kitty/pleamar_reload_all.py --all
   ```
10. 手动收尾：Telegram 里重新选择 `noctalia` 主题；Qt 应用重启；
    fcitx5/btop/kitty/niri 由脚本 reload。

可选自动监听（每次壁纸换色自动跑 `--all`）：
```sh
cp ~/.config/nixos/home/sources/pleamar-reload/systemd/pleamar-color-watch.service ~/.config/systemd/user/
# service 内写死 /etc/profiles/per-user/zerone/bin/python3，按新机器改
systemctl --user daemon-reload && systemctl --user enable --now pleamar-color-watch.service
```

## 唯一硬前提

`~/.config/pleamar-shell/palette.json` 必须存在、是 JSON 对象，且 `primary` /
`aqua` / `mint` 至少有一个合法 hex 颜色。缺失或损坏时脚本 stderr 输出
`warning: cannot read ...` 并返回 1，**所有目标都不动**。其余输入文件缺失只会跳过对应目标。

## 各文件角色与缺失后果

| 文件 | 角色 | 缺失后果 |
|---|---|---|
| `palette/palette.json` | 颜色来源 | 脚本退出 1，全部不动 |
| `kitty/pleamar_templates/` | 模板兜底（builtin.toml、btop、gtk、kde、qt） | 对应目标日志 `template not found; skipping`，不写文件 |
| `omp/noctalia.json` | omp 主题（需含 `vars` 对象） | 日志 `not found; skipping omp theme`，不创建 |
| `pi/noctalia.json` | pi 主题（需含 `vars` 对象） | 日志 `not found; skipping pi theme`，不创建 |
| `look/config` | Look 配置 | 日志 `Look config not found`，不创建 |
| `niri/mix.kdl`、`niri/noctalia.kdl` | niri 颜色/样式 | 缺任一 → `niri mix.kdl or noctalia.kdl not found; skipping` |
| `niri/config.kdl` | niri 主配置/动画 include | 日志 `not found; skipping niri animation rotation` |
| `niri/animations_config/*.kdl` | include 目标（脚本不检查） | 缺了 niri reload 报错 |
| `niri/current_animation_index` | 动画索引 | 可缺，缺则从 0 开始 |
| `noctalia-community-templates/fastfetch/...jsonc` | fastfetch 模板（固定路径） | 日志 `fastfetch template not found; skipping` |
| `noctalia-community-templates/telegram/...theme` | Telegram 模板（固定路径） | 日志 `telegram template not found; skipping` |
| `fastfetch/config.jsonc` | 完整信息 + 图标配置，`display.key.type: "both-1"` 自动加 nerd-font 图标；脚本只合并 `logo` 和 `display.color`，不动 `modules`；必须严格 JSON（不能有注释） | 跳过 merge，主题文件仍写 |
| `btop/btop.conf` | 需 `color_theme = "noctalia"` | btop 不用生成的主题 |
| `gtk-3.0/gtk.css`、`gtk-4.0/gtk.css` | 需导入 `noctalia.css` | 只打日志，CSS 不生效 |
| `fcitx5/classicui.conf` | 需 `Theme=noctalia` | fcitx5 不用生成的主题 |
| `qt/qt6ct/qt6ct.conf`、`qt/qt5ct/qt5ct.conf` | `color_scheme_path` 指向 `noctalia.conf` | Qt 不用生成的配色 |
| `kitty/theme.conf`、`*/noctalia.*`、`fcitx5/fcitx5-theme/` 等 | 生成产物（脚本会重写） | 备份一份让恢复后立刻可用 |

## 注意 / 坑

- **fastfetch 完整配置**：`config.jsonc` 已换成完整版（title/用户@主机 + os/host/kernel/uptime/packages/shell/terminal/wm/theme/icons/display/cpu/gpu/memory/swap/disk/localip/time/colors，全部带图标，logo 用 small + 6 色）。脚本 `_apply_fastfetch` 只合并主题的 `logo`/`display.color`，**不会重置 `modules` 或 `display.key`**，多次 `--fastfetch` 幂等（已验证第二次 diff 为空）。
- **fastfetch logo 6 色模板**：`~/.local/state/noctalia/community-templates/fastfetch/fastfetch-colors.jsonc` 已改，logo 颜色 1..6 分别取 `primary/secondary/tertiary/error/primary_fixed_dim/outline`。若 noctalia 更新或重下社区模板把它还原成只有 1、2 两色，用备份 `noctalia-community-templates/fastfetch/fastfetch-colors.jsonc` 覆盖回去，否则 logo 其余颜色退回蓝/青默认色。
- **fastfetch logo 颜色微调**：脚本 `_nudge_logo` 会把所有通道都 ≥100 的颜色最小通道压到 99（规避 fastfetch 16 字节 truecolor SGR bug），如 `#e76a6a -> #e7636a`，属正常。
- `~/.config/fastfetch/fastfetch.jsonc` 是旧文件，fastfetch 不读，可删。

- **Qt**：原机器上 `qt6ct.conf` 指向 `serpantinum.conf`，`qt5ct.conf` 指向
  `Darkly.colors`，脚本不改这两个文件。备份里的副本已改成指向 `noctalia.conf`。
- **fcitx5**：`theme.conf` 的 `BlurMask=mask.png` 引用同目录 `mask.png`，别漏。
- **KDE**：`~/.config/kdeglobals` 没备份；脚本发现缺失/过期会自己创建并
  `plasma-apply-colorscheme noctalia`。
- **niri 每次运行都有副作用**：轮换 `mix.kdl` 里 `workspace-switch-3d` 的 style
  （cube / tilt-slide / fold / fan / swivel），并把 `config.kdl` 动画 include 切到下一条。
- 模板查找时 `/nix/store/*-{pleamar-shell,noctalia,source}*/.../assets/templates`
  中较新版本优先于 `kitty/pleamar_templates/`；后者是 Nix store GC 后的兜底。
- `kitty.conf` 不在备份里（由 NixOS home-manager 生成），只需保证含 `include current-theme.conf`。
