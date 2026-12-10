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
      p10k segment -b ${toString cfg.color} -f 232 -t ${lib.escapeShellArg "${cfg.icon} ${host}"}
    }
    typeset -g POWERLEVEL9K_LEFT_PROMPT_ELEMENTS=(host_banner "''${POWERLEVEL9K_LEFT_PROMPT_ELEMENTS[@]}")
  '';
}
