# Markdown viewer: md-view (pandoc -> browser), its fonts, and the system-wide
# default for markdown files. The stylesheet lives in home/john/optional/md-view.nix.
#
# The default is set here (/etc/xdg/mimeapps.list) rather than with home-manager
# xdg.mimeApps, which would replace the writable ~/.config/mimeapps.list that KDE and
# apps maintain. A markdown entry added to that user file would override this one.
{pkgs, ...}: {
  environment.systemPackages = [
    (pkgs.callPackage ../../../pkgs/md-view.nix {})
  ];

  # Families used by the stylesheet: "Newsreader", "Literata", "Instrument Sans", "Inter",
  # "JetBrains Mono". (nerd-fonts.jetbrains-mono in core is a different family:
  # "JetBrainsMono Nerd Font".)
  fonts.packages = with pkgs; [
    # Names match font *file* names (case-sensitive), e.g. InstrumentSans[wdth,wght].ttf.
    # Not in the binary cache: building it downloads the whole google/fonts repo (~2.9 GB)
    # whenever nixpkgs bumps its revision. Output is only ~3 MB.
    (google-fonts.override {fonts = ["Newsreader" "Literata" "InstrumentSans"];})
    inter
    source-serif
    jetbrains-mono
  ];

  xdg.mime.defaultApplications = {
    "text/markdown" = "md-view.desktop";
    "text/x-markdown" = "md-view.desktop";
  };
}
