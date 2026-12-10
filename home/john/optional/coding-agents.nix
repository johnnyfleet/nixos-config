# Coding-agent toolkit for a box you SSH into and leave sessions running on:
# Claude Code, opencode (OpenRouter), herdr, tmux with agent markers/sidebar,
# direnv + nix-direnv for project devshells, and gh.
#
# Optional sops secrets, declared on the NixOS side with owner = "john"
# (see hosts/agent-box/default.nix):
#   openrouter-api-key  -> opencode, via {file:...} (./opencode.nix)
#   github-token        -> GH_TOKEN for gh, and git over https via gh's credential helper
# Hosts without them still get the tools - log in with `/connect` / `gh auth login`.
{
  lib,
  osConfig,
  pkgs,
  ...
}: let
  githubToken = osConfig.sops.secrets."github-token" or null;
in {
  imports = [
    ./opencode.nix
    ./tmux.nix
    ./claude-agents.nix # tmux window markers + sidebar for agent state
  ];

  programs.direnv = {
    enable = true;
    enableZshIntegration = true;
    nix-direnv.enable = true;
    config.global.hide_env_diff = true;
  };

  programs.gh = {
    enable = true;
    gitCredentialHelper.enable = true; # git push over https uses GH_TOKEN
    settings.git_protocol = "https";
  };

  home.packages = with pkgs; [
    claude-code # log in interactively once: run `claude`, open the URL on the laptop
    herdr # agent multiplexer
    python3 # allows herdr to suspend and resume sessions.
  ];

  # Read at shell start from /run/secrets - the token never enters the Nix store.
  programs.zsh.initContent = lib.mkIf (githubToken != null) ''
    [[ -r ${githubToken.path} ]] && export GH_TOKEN="$(<${githubToken.path})"
  '';
}
