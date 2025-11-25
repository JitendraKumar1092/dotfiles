# Edit this configuration file to define what should be installed on
# your system.  Help is available in the configuration.nix(5) man page
# and in the NixOS manual (accessible by running ‘nixos-help’).

{ config, pkgs, ... }:

{
  imports =
    [ # Include the results of the hardware scan.
      ./hardware-configuration.nix
    ];

  # Bootloader.
  boot.loader.systemd-boot.enable = true;
  boot.loader.efi.canTouchEfiVariables = true;

  networking.hostName = "nixos"; # Define your hostname.
  # networking.wireless.enable = true;  # Enables wireless support via wpa_supplicant.

  # Configure network proxy if necessary
  # networking.proxy.default = "http://user:password@proxy:port/";
  # networking.proxy.noProxy = "127.0.0.1,localhost,internal.domain";

  # Enable networking
  networking.networkmanager.enable = true;
  programs.hyprland.enable = true;

  # Set your time zone.
  time.timeZone = "Asia/Kolkata";
  programs.waybar.enable = true;

  # Select internationalisation properties.
  i18n.defaultLocale = "en_IN";

  i18n.extraLocaleSettings = {
    LC_ADDRESS = "en_IN";
    LC_IDENTIFICATION = "en_IN";
    LC_MEASUREMENT = "en_IN";
    LC_MONETARY = "en_IN";
    LC_NAME = "en_IN";
    LC_NUMERIC = "en_IN";
    LC_PAPER = "en_IN";
    LC_TELEPHONE = "en_IN";
    LC_TIME = "en_IN";
  };

  # Enable the X11 windowing system.
  services.xserver.enable = true;
  programs.niri.enable = true;
  
  xdg.portal.enable = true;
  xdg.portal.extraPortals = [pkgs.xdg-desktop-portal-wlr pkgs.xdg-desktop-portal-gtk pkgs.xdg-desktop-portal-gnome];
  nix.extraOptions = ''
    keep-outputs = true
    keep-derivations = true
    experimental-features = nix-command flakes
    accept-flake-config = true
  '';
  # Enable the GNOME Desktop Environment.
  services.xserver.displayManager.sddm.enable = true;
  services.xserver.desktopManager.gnome.enable = false;
 services.xserver.displayManager.defaultSession = "niri";

  
  # Configure keymap in X11
  

  # Enable CUPS to print documents.
  services.printing.enable = true;
  security.polkit.enable = true;

  # Enable sound with pipewire.
  security.rtkit.enable = true;
 
  # Enable touchpad support (enabled default in most desktopManager).
  # services.xserver.libinput.enable = true;

  # Define a user account. Don't forget to set a password with ‘passwd’.
  users.users.kappi = {
    isNormalUser = true;
    description = "kappi";
    extraGroups = [ "networkmanager" "wheel" "audio" ];
    packages = with pkgs; [
    #  thunderbird
    ];
  };

  # Enable automatic login for the user.
  services.displayManager.autoLogin.enable = true;
  services.displayManager.autoLogin.user = "kappi";

  # Workaround for GNOME autologin: https://github.com/NixOS/nixpkgs/issues/103746#issuecomment-945091229
  systemd.services."getty@tty1".enable = false;
  systemd.services."autovt@tty1".enable = false;

  # Install firefox.
  programs.firefox.enable = true;
  #programs.slack.enable = true;
  # Allow unfree packages
  nixpkgs.config.allowUnfree = true;
              nixpkgs.config.permittedInsecurePackages = [
                "ventoy-1.1.05"
              ];
  # List packages installed in system profile. To search, run:
  # $ nix search wget
  environment.systemPackages = with pkgs; [
  python312
  python313Packages.pip
  kitty
  vim
  neovim
  vscode
  alacritty
  slurp
  wofi
  mako
  ventoy
  waybar
  libnotify
  git
  grim
  brightnessctl
  cliphist
  swww
  feh
  tmux
  tmate
  nemo
  google-chrome
  wl-clipboard
  zsh-powerlevel10k
  zsh-autosuggestions
  xwayland-satellite
  zoxide
  slack
  xwayland
  btop
  polkit_gnome
  tesseract
  layan-gtk-theme
  kora-icon-theme
  catppuccin-cursors.mochaLight
  lxappearance
  zsh-powerlevel10k
  bluez
  # Optional: GUI for setting GTK themes 
  #  vim # Do not forget to add an editor to edit configuration.nix! The Nano editor is also installed by default.
  #  wget
  ];
fonts.packages= with pkgs; [noto-fonts noto-fonts-emoji font-awesome nerd-fonts.noto];
  # Some programs need SUID wrappers, can be configured further or are
  # started in user sessions.
  # programs.mtr.enable = true;
  # programs.gnupg.agent = {
  #   enable = true;
  #   enableSSHSupport = true;
  # };

 # List services that you want to enable:

  # Enable the OpenSSH daemon.
  services.openssh.enable = true;
  services.dbus.enable = true;
  #zsh stuff
  programs.zsh = {
    enable = true;
    enableCompletion = true;
    enableBashCompletion = true;
    autosuggestions.enable = true;
    syntaxHighlighting.enable = true;
    histSize = 10000;
    shellAliases = {
      #...
    };
    setOptions = [
      "AUTO_CD"
    ];
     };
  users.defaultUserShell = pkgs.zsh;
  #system.userActivationScripts.zshrc = "touch .zshrc";
  environment.shells = with pkgs; [ zsh ];
  # Audio stuff
  services.pipewire = {
    enable = true;

    # Enable ALSA and PulseAudio support
    alsa.enable = true;
    alsa.support32Bit = true; # Optional, for 32-bit apps (e.g. Steam)
    systemWide = true;

    pulse.enable = true; # Enables PulseAudio server via PipeWire

    jack.enable = true; # Optional, if you use JACK

    # Use WirePlumber (modern session manager)
    wireplumber.enable = true;
  };
      
    environment.variables = {
    GTK_THEME = "Layan-dark";
    XCURSOR_THEME = "Catppuccin-Mocha-Light-Cursors";
    XCURSOR_SIZE = "24";
  };

  services.mpd = {
    enable = true;
    musicDirectory = "/mnt/share/Music";
    network.listenAddress = "any";
    extraConfig = ''
      audio_output {
        type "pipewire"
        name "PipeWire Sound Server"
      }
    '';
  };

  systemd.services.mpd.serviceConfig.SupplementaryGroups = [ "pipewire" ];
  boot.binfmt.emulatedSystems = ["aarch64-linux"];
  nix.settings.max-jobs="auto";
  nix.settings.cores = 0;
     
  # Open ports in the firewall.
  # networking.firewall.allowedTCPPorts = [ ... ];
  # networking.firewall.allowedUDPPorts = [ ... ];
  # Or disable the firewall altogether.
  # networking.firewall.enable = false;

  # This value determines the NixOS release from which the default
  # settings for stateful data, like file locations and database versions
  # on your system were taken. It‘s perfectly fine and recommended to leave
  # this value at the release version of the first install of this system.
  # Before changing this value read the documentation for this option
  # (e.g. man configuration.nix or on https://nixos.org/nixos/options.html).
  system.stateVersion = "25.05"; # Did you read the comment?

}
