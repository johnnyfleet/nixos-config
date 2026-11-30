# Mergeable list of folders Baloo should not index. Any module can append to
# modules.baloo.excludeFolders; the merged list is written to baloofilerc.
{
  config,
  lib,
  ...
}: let
  cfg = config.modules.baloo;
in {
  options.modules.baloo.excludeFolders = lib.mkOption {
    type = lib.types.listOf lib.types.str;
    default = [];
    description = "Absolute folder paths (with trailing slash) excluded from Baloo indexing.";
  };

  config = lib.mkIf (cfg.excludeFolders != [] && config.programs.plasma.enable) {
    programs.plasma.configFile.baloofilerc.General."exclude folders" =
      lib.concatStringsSep "," (lib.unique cfg.excludeFolders);
  };
}
