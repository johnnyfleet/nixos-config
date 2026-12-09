{pkgs, ...}: {
  environment = {
    systemPackages = with pkgs; [
      blueman
      chromium
      #deja-dup
      #drawing
      elementary-xfce-icon-theme
      evince
      firefox
      #foliate
      font-manager
      #gimp-with-plugins
      file-roller
      gnome-disk-utility
      #inkscape-with-extensions
      libqalculate
      #libreoffice
      orca
      pavucontrol
      qalculate-gtk
      #thunderbird
      wmctrl
      xclip
      xcolor
      xdo
      xdotool
      catfish
      gigolo
      orage
      xfburn
      xfce4-appfinder
      xfce4-clipman-plugin
      xfce4-cpugraph-plugin
      xfce4-dict
      xfce4-fsguard-plugin
      xfce4-genmon-plugin
      xfce4-netload-plugin
      xfce4-panel
      xfce4-pulseaudio-plugin
      xfce4-systemload-plugin
      xfce4-weather-plugin
      xfce4-whiskermenu-plugin
      xfce4-xkb-plugin
      xfdashboard
      xev
      xsel
      xtitle
    ];
  };

  hardware = {
    bluetooth.enable = true;
  };

  programs = {
    dconf.enable = true;
    gnupg.agent = {
      enable = true;
      enableSSHSupport = true;
    };
    thunar = {
      enable = true;
      plugins = with pkgs; [
        thunar-archive-plugin
        thunar-media-tags-plugin
        thunar-volman
      ];
    };
  };

  # LightDM falls back to this when the user's saved session (AccountsService) is
  # missing or "default" - without it, login fails with "failed to start session".
  services.displayManager.defaultSession = "xfce";

  # Unlock the keyring at the LightDM login. Autologin is left to each host.
  security.pam.services.lightdm.enableGnomeKeyring = true;

  services = {
    blueman.enable = true;
    gnome.gnome-keyring.enable = true;
    pipewire = {
      enable = true;
      alsa = {
        enable = true;
        support32Bit = true;
      };
      pulse.enable = true;
    };
    xserver = {
      enable = true;
      xkb.layout = "us";
      xkb.variant = "";
      excludePackages = with pkgs; [
        xterm
      ];
      displayManager = {
        lightdm = {
          enable = true;
          greeters.slick.enable = true;
        };
      };
      desktopManager.xfce.enable = true;
    };
  };

  #sound.enable = true;

  ############################# DISPLAY #########################

  # services.xserver.videoDrivers = [ "qxl" ];
}
