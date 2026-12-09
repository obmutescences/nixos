{ pkgs, config, inputs, lib, ... }: {

  imports = [
    ./variables.nix

	../../core/home.nix
  ];

  # nixpkgs.overlays = lib.mkForce null;

  home = {
    # Import my profile picture, used by the hyprpanel dashboard
    file.".face.icon" = { source = ./profile_picture.png; };

    # Don't touch this
    stateVersion = "26.11";
  };

  programs.home-manager.enable = true;

  # RustDesk 用户侧 --server 也要求 allow-drm-capture；开关只存在于 GUI，且会被重写，
  # 所以用 activation 幂等补进 [options]。root 侧由 systemd 单元的环境变量覆盖。
  home.activation.rustdeskDrmCapture = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    cfg="$HOME/.config/rustdesk/RustDesk2.toml"
    mkdir -p "$HOME/.config/rustdesk"
    touch "$cfg"
    if ! grep -q '^allow-drm-capture[[:space:]]*=' "$cfg"; then
      if grep -q '^\[options\]' "$cfg"; then
        ${pkgs.gnused}/bin/sed -i "/^\[options\]/a allow-drm-capture = 'Y'" "$cfg" || true
      else
        printf "\n[options]\nallow-drm-capture = 'Y'\n" >> "$cfg"
      fi
    fi
  '';
}
