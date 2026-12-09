# RustDesk DRM/Wayland 无人值守构建 — 更新与维护说明

本目录是 RustDesk 的本地源码构建 + NixOS root service，用于 niri（Wayland）下的锁屏/登录界面无人值守访问。

## 0. 给 AI 的操作手册（下次直接照做）

> 用户说“按 `home/system/rustdesk/README.md` 更新 / 停用 / 启用 RustDesk”时，先读本节。
> 用户下次只需要说：**“读 `home/system/rustdesk/README.md`，按里面的 AI 手册更新/停用/启用 RustDesk”**。
> 所有路径都相对 `/home/zerone/.config/nixos`。AI 不要尝试执行 `sudo`，只做文件修改和 `nixos-rebuild build`，最后把 `switch` 命令交给用户。

### 0.1 先判断当前状态

```bash
cd /home/zerone/.config/nixos
grep -n 'pkgs.rustdesk-drm' nixos/utils.nix
grep -n 'home/system/rustdesk' core/nixos.nix
grep -n 'services.rustdesk.enable' hosts/sy-company/configuration.nix
systemctl is-active rustdesk 2>&1
```

| 结果 | 状态 |
|---|---|
| 三处都没有 `#`，服务 `active` | 已启用 |
| 三处都有 `#`，服务 `inactive` / `not-found` | 已停用 |
| 只有一两处有 `#` | 半配置状态，先补齐三处再继续 |
| 文件有 `#` 但服务仍 `active` | 改完还没 `nixos-rebuild switch` |

### 0.2 更新到最新版（AI 执行顺序）

> 如果当前是停用状态，先把 `core/nixos.nix` 的 `../home/system/rustdesk` 恢复（只恢复 import 即可，不需要打开 `services.rustdesk.enable`），否则 `pkgs.rustdesk-drm` 属性不存在，无法 build 验证；更新完可以再注释回去。

1. 查最新 tag：
   ```bash
   curl -s https://api.github.com/repos/rustdesk/rustdesk/releases/latest | jq -r .tag_name
   ```
2. 备份 `home/system/rustdesk/package.nix`，把 `version` 改成新 tag。
3. 算源码 hash：
   ```bash
   nix run nixpkgs#nix-prefetch-git -- \
     --url https://github.com/rustdesk/rustdesk \
     --rev <新tag> --fetch-submodules
   ```
   把 `"hash": "sha256-..."` 填进 `package.nix` 的 `src.hash`。
4. 算 cargoHash：
   - 先把 `package.nix` 的 `cargoHash` 临时设为 `lib.fakeHash`
   - 然后：
     ```bash
     nix build '.#nixosConfigurations.zerone-company.pkgs.rustdesk-drm' -L 2>&1 | grep -A3 'hash mismatch'
     ```
   - 把报错里的 `got: sha256-...` 填进 `cargoHash`，再 build 一次
5. 检查 libdrmtap pin 是否变化：
   ```bash
   curl -sL https://raw.githubusercontent.com/rustdesk/rustdesk/<新tag>/build.py | grep LIBDRMTAP_SHA_PINNED
   ```
   如果与 `libdrmtap.nix` 的 `src.rev` 不同，按第 4 节更新 `rev` / `hash` / `version`。
6. 验证系统配置（不需要 sudo）：
   ```bash
   nixos-rebuild build --flake '.#zerone-company'
   ```
7. 成功后再让用户执行：
   ```bash
   sudo nixos-rebuild switch --flake ~/.config/nixos#zerone-company
   ```
8. 更新本文件第 2 节的 pin 表（版本、三个 hash、libdrmtap rev），保证下次 AI 读到的值准确。

### 0.3 停用（必须同时注释三处）

1. `nixos/utils.nix`：把 `pkgs.rustdesk-drm` 这一行前面加 `#`
2. `core/nixos.nix`：把 `../home/system/rustdesk` 这一行前面加 `#`
3. `hosts/sy-company/configuration.nix`：把 `services.rustdesk.enable = true;` 这一行前面加 `#`

不要动 `hosts/sy-company/home.nix` 的 `home.activation.rustdeskDrmCapture`：它只往用户配置写 `allow-drm-capture`，不引用包，留着无副作用（用户明确要求彻底清理时才注释）。

改完：

```bash
nixos-rebuild build --flake '.#zerone-company'
```

成功后再让用户 `sudo nixos-rebuild switch ...`。切换后：

```bash
systemctl is-active rustdesk    # 应为 inactive
systemctl is-enabled rustdesk   # 应为 not-found
```

`/usr/lib/rustdesk` 可能作为旧 tmpfiles 软链残留，无害；重启或手动 `sudo rm` 才会消失，不是必须。

### 0.4 启用（反向操作）

1. 去掉三处的 `#`（0.3 的三行）
2. `nixos-rebuild build --flake '.#zerone-company'`
3. 让用户 `sudo nixos-rebuild switch --flake ~/.config/nixos#zerone-company`
4. 切换后验证：
   ```bash
   systemctl is-active rustdesk          # active
   ls -l /usr/lib/rustdesk               # 指向 libdrmtap store 路径
   journalctl -u rustdesk -b --no-pager | grep -i libdrmtap
   pgrep -af 'rustdesk --server'
   tr '\0' '\n' < /proc/<server-pid>/environ | grep '^HOME='
   ```
   `HOME` 必须是 `/home/zerone`，不能是 `/root`。

**密码和 ID 不会因为停用/启用丢失**。它们存在：

- `/root/.config/rustdesk/RustDesk.toml`（root 服务，权威）
- `~/.config/rustdesk/RustDesk.toml`

不要删除这两个目录，不要重置密码。停用期间密码仍保存在磁盘上；重新启用后 service 直接读 root 配置。

### 0.5 红线（AI 必须遵守）

- 不删除 `/root/.config/rustdesk` 或 `~/.config/rustdesk`，不改 `password` / `enc_id`。
- 不尝试运行 `sudo`；`nixos-rebuild switch` 永远交给用户。
- 不只注释一两处就 build：要么三处全注释，要么三处全放开。
- 不把 `nix flake update` 当成 RustDesk 更新：它只更新 flake inputs，RustDesk 的 pin 在第 2 节。
- 改文件前先备份（`cp <file> <file>.bak`）或确认在 git 里，改完用 `git diff` 给用户看。
- 如果构建卡在 `webm` 或 `make-build-reproducible.patch`，按第 6 节处理，不要盲目删功能。

### 0.6 一句话状态判断

```bash
systemctl is-active rustdesk && grep -q '^[^#]*pkgs.rustdesk-drm' nixos/utils.nix && echo ENABLED || echo DISABLED-OR-BROKEN
```

## 1. 目录内容

| 文件 | 作用 |
|---|---|
| `default.nix` | NixOS 模块：`services.rustdesk` 选项、root `--service` systemd 单元、`/usr/lib/rustdesk` tmpfiles、`pkgs.rustdesk-drm` overlay |
| `package.nix` | RustDesk 源码构建（版本、src hash、cargoHash、`drm`/`drm-wake` feature、xdotool 包装） |
| `libdrmtap.nix` | libdrmtap 构建（DRM/KMS 抓屏库，上游固定 SHA、`-Dhelper=disabled`） |
| `make-build-reproducible.patch` | 上游可复现补丁（去掉构建时间） |
| `README.md` | 本文件 |

引用位置（停用 / 启用就是同时改这三处，详见第 0.3 / 0.4 节）：

- `core/nixos.nix`：`../home/system/rustdesk`
- `nixos/utils.nix`：`pkgs.rustdesk-drm`
- `hosts/sy-company/configuration.nix`：`services.rustdesk.enable = true;`

## 2. 当前 pin（手动维护）

| 项 | 值 | 位置 |
|---|---|---|
| RustDesk 版本 | `1.5.5` | `package.nix` 的 `version` |
| RustDesk 源码 hash | `sha256-B/sdmBqUIIAGLlZnMAp1RsktebXVLO8JcA6F9wjwgqQ=` | `package.nix` 的 `src.hash` |
| cargoHash | `sha256-RyMqyp5PvXKJgiJIVEC8ebSwX5ijmEaj6l4/E/e4GuU=` | `package.nix` 的 `cargoHash` |
| libdrmtap 版本 | `0.6.1` | `libdrmtap.nix` 的 `version` |
| libdrmtap rev | `12600215d37ae66417a8dcef1e56c01ccf2933ac` | `libdrmtap.nix` 的 `src.rev` |
| libdrmtap hash | `sha256-GIUlV15ihiZ1sler4YZCCWpWRixRPVyPzCYBFILVX5o=` | `libdrmtap.nix` 的 `src.hash` |

这些值 **不会** 被 `nix flake update` 修改。`nix flake update` 只更新 flake inputs（nixpkgs、home-manager 等）。

运行时开关：

- root service 的环境变量 `RUSTDESK_DRM_CAPTURE=Y`（`default.nix`）
- 用户侧 `~/.config/rustdesk/RustDesk2.toml` 的 `[options] allow-drm-capture = 'Y'`（home-manager activation 幂等维护）
- `allow-drm-capture` 是上游的显式同意开关，默认关闭；两边都开才会走 DRM。

## 3. 更新 RustDesk

### 3.1 查最新版本

```bash
curl -s https://api.github.com/repos/rustdesk/rustdesk/releases/latest | jq -r .tag_name
```

### 3.2 改版本号

编辑 `home/system/rustdesk/package.nix`：

```nix
version = "1.5.6";  # 改成新版本
```

### 3.3 算源码 hash

方式 A（推荐，直接得到 SRI hash）：

```bash
nix run nixpkgs#nix-prefetch-git -- \
  --url https://github.com/rustdesk/rustdesk \
  --rev 1.5.6 \
  --fetch-submodules
```

输出里的 `"hash": "sha256-..."` 填进 `src.hash`。

`--fetch-submodules` 必须保留（`fetchFromGitHub` 开了 `fetchSubmodules = true`）。

方式 B（fakeHash 法）：把 `src.hash` 临时改成 `lib.fakeHash`，build 一次，让 Nix 报出 `got: sha256-...`，再填回去。

### 3.4 算 cargoHash

先把 `cargoHash` 临时改成：

```nix
cargoHash = "sha256-AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA=";
```

然后：

```bash
cd ~/.config/nixos
nix build '.#nixosConfigurations.zerone-company.pkgs.rustdesk-drm' -L 2>&1 | grep "got:"
```

输出类似：

```
got:    sha256-xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx=
```

填进 `package.nix` 的 `cargoHash`，再 build 一次。

如果新版本 `Cargo.lock` 没变，`cargoHash` 可能不用改；但 RustDesk 每次版本发布基本都会变，按报错为准。

### 3.5 只编译包（可选，先确认能过）

```bash
cd ~/.config/nixos
nix build '.#nixosConfigurations.zerone-company.pkgs.rustdesk-drm' --no-link -L
```

### 3.6 重建系统

```bash
sudo nixos-rebuild switch --flake ~/.config/nixos#zerone-company
```

## 4. 更新 libdrmtap

libdrmtap 的版本由 RustDesk 发布时的 `build.py` 固定，通常不需要动。更新 RustDesk 后检查：

```bash
curl -sL https://raw.githubusercontent.com/rustdesk/rustdesk/1.5.6/build.py | grep LIBDRMTAP_SHA_PINNED
```

如果 SHA 与 `libdrmtap.nix` 的 `rev` 不同：

1. 改 `libdrmtap.nix` 的 `src.rev` 为新 SHA。
2. 算 hash：

```bash
nix run nixpkgs#nix-prefetch-git -- \
  --url https://github.com/rustdesk-org/libdrmtap \
  --rev <新SHA>
```

3. 版本号看该 SHA 的 `meson.build`：

```bash
curl -sL https://raw.githubusercontent.com/rustdesk-org/libdrmtap/<新SHA>/meson.build | head -5
```

把 `project(version: 'x.y.z')` 填进 `libdrmtap.nix` 的 `version`。

注意：RustDesk 的 loader 有 ABI gate（major 必须一致、minor 不能高于构建时镜像的 6）。不要手动混用不兼容的 libdrmtap。

## 5. 只更新 flake inputs

```bash
cd ~/.config/nixos
nix flake update
sudo nixos-rebuild switch --flake .#zerone-company
```

效果：

- nixpkgs、home-manager 等更新
- **RustDesk 和 libdrmtap 的 pin 不变**，仍是当前版本
- 如果 nixpkgs 的 `libsciter` 变化导致 RustDesk 编译失败，需要单独处理（见第 6 节）

## 6. 常见问题

### 6.1 `postPatch` 报 webm 文件不存在

`package.nix` 里有：

```nix
sed -e '1i #include <cstdint>' -i $cargoDepsCopy/*/webm-1.1.0/src/sys/libwebm/mkvparser/mkvparser.cc
sed -e '1i #include <cstdint>' -i $cargoDepsCopy/*/webm-sys-1.0.4/libwebm/mkvparser/mkvparser.cc
```

上游如果升级了 `webm` / `webm-sys`，这里两个版本号要跟着 `Cargo.lock` 改：

```bash
grep -A2 'name = "webm' /nix/store/<rustdesk-src>/Cargo.lock
```

### 6.2 可复现 patch 应用失败

`make-build-reproducible.patch` 改的是 `libs/hbb_common/src/lib.rs` 的 `build_date`。上游改了这个文件会导致 patch 失败。

临时处理：把 `package.nix` 的 `patches = [ ./make-build-reproducible.patch ];` 改成 `patches = [ ];`（只影响构建可复现性，不影响功能）。

### 6.3 libsciter 不兼容

nixpkgs 的 `libsciter` 是独立版本。升级 RustDesk 后如果链接报错，先确认 `libsciter` 版本是否还满足 rustdesk 的 `sciter` crate；必要时在 `package.nix` 里 pin 一个可用的 `libsciter`，或等 nixpkgs 更新。

### 6.4 service 启动失败

检查：

```bash
systemctl status rustdesk
journalctl -u rustdesk -b --no-pager | tail -50
```

重点看：

- `/usr/lib/rustdesk/libdrmtap.so.0` 是否存在（tmpfiles 是否执行）
- `libdrmtap loaded ... 0.6.1` 是否出现
- `RUSTDESK_DRM_CAPTURE=Y` 是否在环境里（`systemctl show rustdesk -p Environment`）

手动确认软链：

```bash
ls -l /usr/lib/rustdesk
readlink -f /usr/lib/rustdesk/libdrmtap.so.0
```

### 6.5 锁屏能连但黑屏 / 只有 30 FPS

- DRM 路径固定约 30 FPS 是上游已知限制（issue #16175），日常操作够用
- niri 不在官方测试矩阵（GNOME/KDE/GDM/SDDM/greetd），如果出现黑屏，先看 `journalctl -u rustdesk` 是否 fallback 到 PipeWire
- 显示器息屏后无画面，等 1–2 秒让 `drm-wake` 的 uinput 合成事件唤醒

### 6.6 锁屏 + 手动息屏后第一次连接冻结（重连一次就好）

现象：锁屏 → 手动息屏（niri 的 `Mod+Shift+P power-off-monitors`）→ 远程第一次连接能看到画面但冻结，输密码无反应；断开重连后正常。

原因：DRM 捕获需要 active CRTC；输出被 DPMS 关闭后没有 scanout。连接时 `drm-wake` 会用 uinput 合成指针事件唤醒显示器，但首次 capture handshake 可能已经拿到唤醒前的 display list/CRTC，流和输入映射停在旧状态；重连会重新 handshake，所以第二次正常。属于上游 DRM wake 的竞态/已知限制（#15420 的 “Requires an active CRTC”、#16356 的 wake 行为），niri 不在官方测试矩阵。

处理：

- **可以不管**：第一次连接用来唤醒，断开，第二次正常用。锁屏仍在，仍需密码，没有绕过安全问题。
- 第一次连接后等 5–10 秒再操作；仍冻结就重连。
- 不要为了这个关掉 `drm-wake`（`enable-drm-display-wake=N`）：那会导致息屏后完全无法捕获。
- 如果频繁遇到，锁屏时不要手动息屏（保持显示器开着），或向上游报 issue（附 niri、1.5.5、日志）。

## 7. 升级后验证清单

```bash
# 1. 服务状态
systemctl status rustdesk

# 2. DRM 是否加载
journalctl -u rustdesk -b --no-pager | grep -i "libdrmtap\|drm:"

# 3. 版本
/nix/store/<新路径>/bin/rustdesk --version

# 4. 二进制里是否有 DRM 代码
P=$(dirname "$(readlink -f "$(command -v rustdesk)")")
strings "$P/../lib/rustdesk/rustdesk" | grep -i "libdrmtap\|drmtap_grab_packet"
```

功能验证顺序：

1. 已登录桌面 → 远程连接，确认不弹 portal 授权
2. 锁屏 → 远程能看到锁屏，输密码能解锁
3. 息屏 → 连接能唤醒并出画面
4. 重启 → SDDM 登录界面可连（可选）

## 8. 回滚

改动都在 git 里：

```bash
cd ~/.config/nixos
git diff home/system/rustdesk
git checkout -- home/system/rustdesk
sudo nixos-rebuild switch --flake .#zerone-company
```

或者直接回滚上一个系统 generation：

```bash
sudo nixos-rebuild switch --rollback
```

## 9. 相关上游链接

- DRM/KMS 捕获 PR: https://github.com/rustdesk/rustdesk/pull/15420
- 1.5.4 全包内置 DRM: https://github.com/rustdesk/rustdesk/pull/17089
- niri DMA-BUF portal 修复: https://github.com/rustdesk/rustdesk/pull/17175
- libdrmtap: https://github.com/rustdesk-org/libdrmtap
- 30 FPS 限制 issue: https://github.com/rustdesk/rustdesk/issues/16175
