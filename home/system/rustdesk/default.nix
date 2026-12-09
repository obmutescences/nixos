{ config, lib, pkgs, ... }:
let
  cfg = config.services.rustdesk;

  libdrmtap = pkgs.callPackage ./libdrmtap.nix { };
  rustdesk = pkgs.callPackage ./package.nix { };
in
{
  options.services.rustdesk = {
    enable = lib.mkEnableOption "RustDesk 无人值守远程桌面服务（DRM/KMS 捕获，开机常驻）";

    package = lib.mkOption {
      type = lib.types.package;
      default = rustdesk;
      description = "提供 rustdesk 二进制的包（默认使用 1.5.5 + drm feature 的本地构建）。";
    };
  };

  config = lib.mkMerge [
    # 给 environment.systemPackages 提供 pkgs.rustdesk-drm（GUI 与 service 用同一份构建）。
    {
      nixpkgs.overlays = [
        (final: prev: {
          rustdesk-drm = final.callPackage ./package.nix { };
        })
      ];
    }

    (lib.mkIf cfg.enable {
    # libdrmtap 在 root --service 里以绝对路径 /usr/lib/rustdesk/libdrmtap.so.0 dlopen，
    # NixOS 没有 /usr/lib，用 tmpfiles 建目录软链。
    systemd.tmpfiles.rules = [
      "d /usr/lib 0755 root root -"
      "L+ /usr/lib/rustdesk - - - - ${libdrmtap}/lib"
    ];

    systemd.services.rustdesk = {
      description = "RustDesk";
      requires = [ "network-online.target" ];
      after = [ "network-online.target" "systemd-user-sessions.service" ];
      wantedBy = [ "multi-user.target" ];

      # 与上游 deb 的 service 单元等价；额外把 RUSTDESK_DRM_CAPTURE 交给 root 服务，
      # 这样 _drm producer 不依赖 root 的 GUI 配置也存在。
      path = with pkgs; [
        cfg.package
        # get_home() 用 `getent passwd` 解析 HOME；缺了它 pipeline 返回空，
        # --server 会带着 HOME=/root 运行，读不到用户配置（永久密码为空）→ 每次都要本机同意。
        getent
        procps
        util-linux
        sudo
        coreutils
        gnugrep
        gawk
        findutils
        bash
        xdotool
      ];

      environment = {
        RUSTDESK_DRM_CAPTURE = "Y";
        PULSE_LATENCY_MSEC = "60";
        PIPEWIRE_LATENCY = "1024/48000";
        # GUI 由 package 内的 wrapper 提供；这里给 root service / sudo -E 继承路径，
        # 让 libdrmtap 的 EGL detile 和 X11 的 libxdo 都能 dlopen 到。
        LD_LIBRARY_PATH = lib.makeLibraryPath [
          pkgs.xdotool
          pkgs.libglvnd
          pkgs.mesa
          pkgs.libdrm
        ];
      };

      serviceConfig = {
        Type = "simple";
        ExecStart = "${cfg.package}/bin/rustdesk --service";
        ExecStop = "-${pkgs.procps}/bin/pkill -f 'rustdesk --'";
        Restart = "always";
        RestartSec = 5;
        User = "root";
        KillMode = "mixed";
        TimeoutStopSec = 30;
        LimitNOFILE = 100000;
      };
    };
    })
  ];
}
