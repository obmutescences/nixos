{ pkgs, inputs, ... }: {

  fonts = {
    packages = with pkgs; [
      noto-fonts
      noto-fonts-color-emoji
	  noto-fonts-cjk-sans
	  nerd-fonts.monaspace
	  material-symbols
	  comic-mono
	  ubuntu-sans
	  ubuntu-sans-mono
	  nerd-fonts.ubuntu-sans
    ];

    enableDefaultPackages = false;

    fontconfig = {
		# Monaspace Radon NF
      defaultFonts = {
		monospace = [ "Comic Code" "AaNLYDSYY (Non-Commercial Use)" ];
        sansSerif = [ "Comic Code" "AaNLYDSYY (Non-Commercial Use)" ] ;
        serif = [ "Comic Code" "AaNLYDSYY (Non-Commercial Use)" ];
        # emoji = [ "Noto Color Emoji" ];
      };
    };
  };
}
