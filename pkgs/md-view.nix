# md-view: render a markdown file to HTML with pandoc + ~/.config/md-view/style.css
# and open it in the default browser. Stand-in for quickmd, which can't be built
# against current nixpkgs (needs the removed webkitgtk_4_0 / libsoup_2_4).
{
  pandoc,
  coreutils,
  gnused,
  xdg-utils,
  writeShellApplication,
  makeDesktopItem,
  symlinkJoin,
}: let
  script = writeShellApplication {
    name = "md-view";
    runtimeInputs = [pandoc coreutils gnused xdg-utils];
    text = ''
      usage() {
        echo "Usage: md-view FILE.md"
        echo "Renders FILE.md with pandoc and opens it in the default browser."
        echo "Stylesheet: ''${XDG_CONFIG_HOME:-$HOME/.config}/md-view/style.css"
        echo "Output:     ''${XDG_RUNTIME_DIR:-/tmp}/md-view/"
      }

      case "''${1:-}" in
        -h | --help) usage; exit 0 ;;
        "") usage >&2; exit 1 ;;
      esac

      file="$1"
      [ -f "$file" ] || { echo "md-view: no such file: $file" >&2; exit 1; }

      dir=$(cd "$(dirname "$file")" && pwd)
      name=$(basename "$file")
      css="''${XDG_CONFIG_HOME:-$HOME/.config}/md-view/style.css"

      # One output file per source path, so re-opening a file refreshes the same page.
      out_dir="''${XDG_RUNTIME_DIR:-/tmp}/md-view"
      mkdir -p "$out_dir"
      id=$(printf '%s' "$dir/$name" | cksum | cut -d' ' -f1)
      out="$out_dir/''${name%.*}-$id.html"

      header=$(mktemp)
      trap 'rm -f "$header"' EXIT
      {
        # <base> makes relative image links resolve next to the source file.
        printf '<base href="file://%s/">\n' "$(printf '%s' "$dir" | sed 's/ /%20/g')"
        printf '<style>\n'
        [ -f "$css" ] && cat "$css"
        printf '\n</style>\n'
      } >"$header"

      # Highlighting off: pandoc's token colours are light-theme only and clash
      # with the stylesheet's dark mode.
      pandoc --from gfm --to html5 --standalone \
        --syntax-highlighting=none \
        --metadata pagetitle="$name" \
        --include-in-header="$header" \
        --output "$out" "$file"

      xdg-open "$out" >/dev/null 2>&1 &
    '';
  };

  desktopItem = makeDesktopItem {
    name = "md-view";
    desktopName = "Markdown Viewer (md-view)";
    comment = "Render markdown with pandoc and open it in the browser";
    exec = "md-view %f";
    icon = "text-markdown";
    mimeTypes = ["text/markdown" "text/x-markdown"];
    categories = ["Utility" "TextTools"];
  };
in
  symlinkJoin {
    name = "md-view";
    paths = [script desktopItem];
    meta.mainProgram = "md-view";
  }
