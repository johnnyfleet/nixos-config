# Config every machine gets, desktop or headless. Import ../desktop (GUI machines)
# or ../server (headless boxes) alongside it.
{
  config,
  pkgs,
  secrets,
  ...
}: {
  imports = [
    ./configuration.nix
    ./gc-optimise.nix
    ./overlays.nix
    ./regular-programs.nix
    ./sops.nix
  ];
}
