# john on agent-box (headless): core shell/editor/git + the coding-agent toolkit.
# No desktop modules.
{...}: {
  imports = [
    ./core/default.nix
    ./optional/coding-agents.nix # claude-code, opencode, herdr, tmux, direnv, gh
    ./optional/login-banner.nix # figlet hostname on login + prompt segment
  ];

  # opencode defaults to DeepSeek on OpenRouter here (cheap routine work).
  # Switch per session with `/models`, or `opencode -m openrouter/deepseek/deepseek-v4-pro`.
  programs.opencode.settings = {
    model = "openrouter/deepseek/deepseek-v4.1-flash";
    small_model = "openrouter/deepseek/deepseek-v4.1-flash";
  };

  home.stateVersion = "27.05";

  programs.home-manager.enable = true;
}
