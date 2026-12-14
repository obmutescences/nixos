{ config, ... }: {
  imports = [
    ../../nixos/amd.nix

	./net.nix
	./pkg.nix

	# core
	../../core/nixos.nix

    ./hardware-configuration.nix
    ./variables.nix
  ];

  home-manager.users."${config.var.username}" = import ./home.nix;

  # 无人值守远程桌面（DRM/KMS 捕获，开机常驻，见 nixos/rustdesk.nix）
  # services.rustdesk.enable = false;

  # Don't touch this
  system.stateVersion = "24.05";
}
