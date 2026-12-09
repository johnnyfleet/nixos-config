# Stylesheet for md-view (package, fonts and mime default: hosts/common/optional/md-view.nix).
{...}: {
  xdg.configFile."md-view/style.css".source = ./md-view/style.css;
}
