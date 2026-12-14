# Setup dev tools like direnv to make it easier for local development.
{
  pkgs,
  inputs,
  system,
  ...
}: {
  imports = [
    ./opencode.nix # opencode AI agent via OpenRouter (key from sops)
  ];

  programs = {
    direnv = {
      enable = true;
      enableBashIntegration = true;
      enableZshIntegration = true;
      nix-direnv.enable = true;
      # Hide the noisy "direnv: export +AR +CC ..." diff line. Loading
      # messages, errors and blocked-.envrc warnings are still shown.
      config.global.hide_env_diff = true;
    };
  };

  home.packages = with pkgs;
    [
      antigravity-cli # `agy`, Google's replacement for gemini-cli
      #warp-terminal
      #windsurf # AI IDE
      claude-code
      claude-monitor
      uv # Python package manager.
      xclip # To enable image paste in claude code.
    ]
    ++ [
      # `deploy .#<host>` - remote deploys with magic rollback (docs/deploy.md). From the flake
      # input, so the CLI matches the activate-rs it builds for each node.
      inputs.deploy-rs.packages.${system}.default
    ];
}
