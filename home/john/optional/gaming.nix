{
  config,
  lib,
  pkgs,
  ...
}: {
  options.gaming.flightgear.enable =
    lib.mkEnableOption "FlightGear flight sim (slow to build, so opt-in per host)";

  config = {
    # Packages that should be installed to the user profile.
    home.packages = with pkgs;
      [
        heroic # Open source installer for GoG and Epic games.
        protonup-qt # Helper GUI to install ProtonGE
        lutris # Game manager
        moonlight-qt # Moonlight came streaming client
        beyond-all-reason # Open source RTS game
      ]
      ++ lib.optionals config.gaming.flightgear.enable [
        flightgear # Open source flight sim
      ];
  };
}
