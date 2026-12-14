# Host banner on login + a coloured hostname segment at the start of the p10k prompt,
# so it's obvious which machine a terminal is on. Import from home/john/<host>.nix and
# optionally pick a colour per host: `modules.loginBanner.color = 39;` (256-colour index).
{
  config,
  lib,
  pkgs,
  osConfig,
  ...
}: let
  cfg = config.modules.loginBanner;
  host = osConfig.networking.hostName;

  # Black text on light colours, white on dark: rough luminance of the xterm-256 colour.
  rgb = i: let
    cube = [0 95 135 175 215 255];
    ansi = [
      [0 0 0]
      [205 0 0]
      [0 205 0]
      [205 205 0]
      [0 0 238]
      [205 0 205]
      [0 205 205]
      [229 229 229]
      [127 127 127]
      [255 0 0]
      [0 255 0]
      [255 255 0]
      [92 92 255]
      [255 0 255]
      [0 255 255]
      [255 255 255]
    ];
    n = i - 16;
    grey = 8 + 10 * (i - 232);
  in
    if i < 16
    then builtins.elemAt ansi i
    else if i >= 232
    then [grey grey grey]
    else map (x: builtins.elemAt cube x) [(n / 36) (lib.mod (n / 6) 6) (lib.mod n 6)];
  luma = c: (299 * builtins.elemAt c 0 + 587 * builtins.elemAt c 1 + 114 * builtins.elemAt c 2) / 1000;
  textColor =
    if cfg.textColor != null
    then cfg.textColor
    else if luma (rgb cfg.color) > 140
    then 232
    else 255;

  # Rendered once at build time - nothing runs figlet at login.
  banner = pkgs.runCommand "login-banner-${host}" {} ''
    ${pkgs.figlet}/bin/figlet -f ${cfg.font} ${lib.escapeShellArg host} > $out
  '';
in {
  options.modules.loginBanner = {
    color = lib.mkOption {
      type = lib.types.ints.between 0 255;
      default = 208;
      description = "256-colour index for the banner and prompt segment.";
    };
    textColor = lib.mkOption {
      type = lib.types.nullOr (lib.types.ints.between 0 255);
      default = null;
      description = "Prompt segment text colour; null picks black or white for contrast.";
    };
    font = lib.mkOption {
      type = lib.types.str;
      default = "slant";
      description = "figlet font name.";
    };
    icon = lib.mkOption {
      type = lib.types.str;
      default = "🤖";
      description = "Shown before the hostname in the prompt segment.";
    };
  };

  # mkAfter so it runs after the p10k config plugin has set the element list.
  config.programs.zsh.initContent = lib.mkAfter ''
    # Banner on login shells only - not on every tmux/herdr pane.
    if [[ -o login && -z $TMUX ]]; then
      # No print -P: oh-my-zsh sets prompt_subst, which would run figlet's backticks.
      print -n $'\e[38;5;${toString cfg.color}m'; cat ${banner}
      print $'\e[38;5;244m'"  $(${pkgs.procps}/bin/uptime -p) · $(nproc) cores · $(free -h | awk '/^Mem/ {print $7}') mem free"$'\e[0m\n'
    fi

    function prompt_host_banner() {
      p10k segment -t ${lib.escapeShellArg "${cfg.icon} ${host}"}
    }
    # Set via params, not `p10k segment -b/-f`: the p10k config's global
    # POWERLEVEL9K_BACKGROUND=238 would override those.
    typeset -g POWERLEVEL9K_HOST_BANNER_BACKGROUND=${toString cfg.color}
    typeset -g POWERLEVEL9K_HOST_BANNER_FOREGROUND=${toString textColor}
    typeset -g POWERLEVEL9K_LEFT_PROMPT_ELEMENTS=(host_banner "''${POWERLEVEL9K_LEFT_PROMPT_ELEMENTS[@]}")
  '';
}
