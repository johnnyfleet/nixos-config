{
  pkgs,
  config,
  configVars,
  ...
}: {
  # Desktop-only bits (mic rescue, KDE/claude aliases, terminal font) are in ../../desktop.
  home.packages = with pkgs; [
    zsh-powerlevel10k
  ];

  programs.zsh = {
    enable = true;
    enableCompletion = true;
    #autosuggestions.enable = true;
    syntaxHighlighting.enable = true;
    initContent = ''
      export MANPAGER='nvim +Man!'
      export GROFF_NO_SGR=1
      mkcd() { mkdir -p "$1" && cd "$1"; }

      eval "$(devenv hook zsh)"
    '';

    shellAliases = {
      ll = "eza -al --icons --color";
      suu = "nh os switch ~/.config/nixos-config && attic push nixos-config /run/current-system";
      sru = "nh os switch github:johnnyfleet/nixos-config --refresh";
      suuu = "nix flake update --flake ~/.config/nixos-config && nh os switch ~/.config/nixos-config && attic push nixos-config /run/current-system";
      sunu = "nix flake update --flake ~/.config/nixos-config";
      gp = "cd ~/.config/nixos-config && git pull";
      sgc = "nh clean all --optimise && sudo /run/current-system/bin/switch-to-configuration boot";
      nf = "fastfetch";
      ff = "fastfetch";
      ap = "attic push nixos-config /run/current-system";
      nt = "nix-tree -- /nix/var/nix/profiles/system-*";
      lg = "sudo nix-env -p /nix/var/nix/profiles/system --list-generations";

      sbj = "ssh root@big-john";
      spi = "ssh pi@raspberrypi";
      sp3 = "ssh john@raspberrypi3";
      soc = "ssh ubuntu@minecraft-server";
      sha = "ssh john@homeassistant";

      ts = "tailscale status";
      tu = "sudo tailscale up --exit-node=";
      tuu = "sudo tailscale up --exit-node=big-john";
      td = "sudo tailscale down";
      ni = "sudo nix-index";
      no = "sudo nix store optimise";
    };

    plugins = [
      {
        name = "powerlevel10k";
        src = pkgs.zsh-powerlevel10k;
        file = "share/zsh-powerlevel10k/powerlevel10k.zsh-theme";
      }
      {
        name = "powerlevel10k-config";
        src = ./p10k;
        file = "p10k.zsh";
      }
      {
        name = "zsh-autosuggestions";
        file = "zsh-autosuggestions.plugin.zsh";
        src = builtins.fetchGit {
          url = "https://github.com/zsh-users/zsh-autosuggestions";
          #rev = "a411ef3e0992d4839f0732ebeb9823024afaaaa8";
          rev = "0e810e5afa27acbd074398eefbe28d13005dbc15";
        };
      }
      {
        name = "claude-code";
        file = "claude-code.plugin.zsh";
        src = builtins.fetchGit {
          url = "https://github.com/1160054/claude-code-zsh-completion";
          rev = "639212dbbe9862ed8b8429ef118d05d4d2658fe6";
        };
      }
    ];

    oh-my-zsh = {
      enable = true;
      plugins = ["git"];
      theme = "robbyrussell";
    };

    history.size = 10000;
    history.path = "${config.xdg.dataHome}/zsh/history";
  };

  # Integrate nix-index into command-not-found in zsh
  programs.nix-index.enable = true;
  programs.pay-respects.enable = true; # For the "pay respects" command in zsh
}
