{ config, lib, pkgs, ... }:
let
  nvidiaSmi = "${config.hardware.nvidia.package.bin}/bin/nvidia-smi";
  nvidiaVersion = lib.getVersion config.hardware.nvidia.package;

  # RTX 4070 Ti Super (21Gbps GDDR6X) 常见显存频率档位：
  #   405 (P8 深度待机) / 810 / 5001 / 10251 / 10501 (满频)
  # 脚本会自动吸附到显卡支持的 >= 该值的最低合法档位，上限自动取显卡最高显存频率。
  # - 810  ：推荐默认（跳过 405 P8，待机功耗仅微涨几瓦）
  # - 5001 ：如果 810 在 4K@144Hz + blur/liquid-glass/3D 切换下仍有轻微掉帧，改为 5001
  minMemClock = 5001;

  # 实测（RTX 4070 Ti Super / 4K@143.999）：静置时 P3 495–645 MHz，工作区切换动画
  # 发出后 0.3–0.8s 才升到 P0 2.6–2.85 GHz。低时钟期间同一动画在 1200 MHz 已占用
  # 约 75% 的 144Hz 帧预算，630 MHz 必然欠帧。把 SM 下限抬到 1500 后，动画开头
  # 即使还没升到 P0 也能在预算内完成（1200 MHz 时约 5.2ms/帧，1500 时约 4.2ms）。
  # 代价：空闲功耗从 ~36W 升到 ~45–55W。若只想覆盖观测峰值可降到 1200；
  # 若重载工作区切换仍掉帧，再上调到 1800。
  minGpuClock = 1500;
in
{
  # 0. RTX 4070 Ti Super (Ada 架构) 使用开源内核模块（595+ 驱动上会自动启用内核原生休眠通知）
  hardware.nvidia.open = true;

  # 1. 开启 NVIDIA Persistence Daemon，保持驱动常驻，避免锁频在客户端断开时被重置
  hardware.nvidia.nvidiaPersistenced = true;

  # 2. 开机及休眠/睡眠唤醒后自动抬高显存频率下限，消除静置进入 P8 后的首帧掉帧
  systemd.services.nvidia-lock-clocks = {
    description = "Lock NVIDIA minimum clocks to prevent Wayland P8 idle stutter";
    wantedBy = [
      "multi-user.target"
      "suspend.target"
      "hibernate.target"
      "hybrid-sleep.target"
      "suspend-then-hibernate.target"
    ];
    after = [
      "nvidia-persistenced.service"
      "nvidia-resume.service"
      "suspend.target"
      "hibernate.target"
      "hybrid-sleep.target"
      "suspend-then-hibernate.target"
    ];
    path = [
      pkgs.coreutils
      pkgs.gawk
    ];
    serviceConfig = {
      Type = "oneshot";
      # 必须为 false，否则休眠唤醒后 systemd 认为服务仍处于 active 状态而不会再次执行
      RemainAfterExit = false;
    };
    script = ''
      set -euo pipefail

      # 驱动升级后、重启前：新 generation 的 nvidia-smi 已换到新版本，但内核里
      # 仍是旧模块，NVML 必然初始化失败（exit 18）。此时锁频做不到，直接跳过，
      # 避免一次正常的 switch 被这个 oneshot 拖成失败。重启后模块与用户态一致，
      # 本服务在开机时正常执行。
      loaded_driver=$(cat /sys/module/nvidia/version 2>/dev/null || true)
      if [ -n "$loaded_driver" ] && [ "$loaded_driver" != "${nvidiaVersion}" ]; then
        echo "NVIDIA kernel module $loaded_driver != userspace ${nvidiaVersion}; reboot required, skipping clock lock" >&2
        exit 0
      fi

      mem_clocks=$(${nvidiaSmi} --query-supported-clocks=mem --format=csv,noheader,nounits | awk '$1 ~ /^[0-9]+$/ { print $1 }' | sort -nu)
      max_mem=$(printf '%s\n' "$mem_clocks" | tail -n1)
      min_mem=$(printf '%s\n' "$mem_clocks" | awk -v target="${toString minMemClock}" '$1 >= target { print $1; exit }')
      min_mem=''${min_mem:-$max_mem}

      if [ -n "$min_mem" ] && [ -n "$max_mem" ]; then
        echo "Locking NVIDIA memory clocks to ''${min_mem},''${max_mem} MHz"
        ${nvidiaSmi} -lmc "''${min_mem},''${max_mem}"
      else
        echo "Warning: unable to query supported NVIDIA memory clocks" >&2
        exit 1
      fi
    '' + lib.optionalString (minGpuClock != null) ''

      gpu_clocks=$(${nvidiaSmi} --query-supported-clocks=gr --format=csv,noheader,nounits | awk '$1 ~ /^[0-9]+$/ { print $1 }' | sort -nu)
      max_gpu=$(printf '%s\n' "$gpu_clocks" | tail -n1)
      min_gpu=$(printf '%s\n' "$gpu_clocks" | awk -v target="${toString minGpuClock}" '$1 >= target { print $1; exit }')
      min_gpu=''${min_gpu:-$max_gpu}

      if [ -n "$min_gpu" ] && [ -n "$max_gpu" ]; then
        echo "Locking NVIDIA graphics clocks to ''${min_gpu},''${max_gpu} MHz"
        ${nvidiaSmi} -lgc "''${min_gpu},''${max_gpu}"
      fi
    '';
  };

  # 3. Niri 官方建议：限制 NVIDIA Wayland 合成器空闲显存缓冲池，避免 VRAM 持续泄漏
  environment.etc."nvidia/nvidia-application-profiles-rc.d/50-limit-free-buffer-pool-in-wayland-compositors.json".text =
    builtins.toJSON {
      rules = [
        {
          pattern = {
            feature = "procname";
            matches = "niri";
          };
          profile = "Limit Free Buffer Pool On Wayland Compositors";
        }
      ];
      profiles = [
        {
          name = "Limit Free Buffer Pool On Wayland Compositors";
          settings = [
            {
              key = "GLVidHeapReuseRatio";
              value = 0;
            }
          ];
        }
      ];
    };
}
