{
  config,
  lib,
  pkgs,
  outputs,
  configLib,
  sops-nix,
  secrets,
  ...
}: {
  #imports = (configLib.scanPaths ./.) ++ (builtins.attrValues outputs.homeManagerModules);
  imports = [
    ./zsh/default.nix
    ./gnupg.nix
  ];

  home.username = "john";
  home.homeDirectory = lib.mkDefault "/home/john";

  # Base ssh client settings. The 1Password agent is added by ../desktop.
  programs.ssh = {
    enable = true;
    enableDefaultConfig = false;
    settings."*" = {
      ForwardAgent = false;
      AddKeysToAgent = "no";
      Compression = false;
      ServerAliveInterval = 0;
      ServerAliveCountMax = 3;
      HashKnownHosts = false;
      UserKnownHostsFile = "~/.ssh/known_hosts";
      ControlMaster = "no";
      ControlPath = "~/.ssh/master-%r@%n:%p";
      ControlPersist = "no";
    };
  };

  # Identity only. Commit signing (needs the laptop's SSH key) is in ../desktop.
  programs.git = {
    enable = true;
    settings.user.name = "John Stephenson";
    settings.user.email = "14134347+johnnyfleet@users.noreply.github.com";
    settings.init.defaultBranch = "main";
  };

  home.sessionVariables = {
    EDITOR = "nvim";
    VISUAL = "nvim";
  };

  programs.neovim = {
    enable = true;
    defaultEditor = true;
    #package = pkgs.neovim;
    vimAlias = true; # Alias vim to nvim
    viAlias = true; # Alias vi to nvim
    vimdiffAlias = true;
    withNodeJs = true;
    withPython3 = true;
    withRuby = false;
    plugins = with pkgs.vimPlugins; [
      nvim-lspconfig
      nvim-treesitter.withAllGrammars
      plenary-nvim
      gruvbox-material
      mini-nvim
      nordic-nvim
      render-markdown-nvim
    ];
  };
}
