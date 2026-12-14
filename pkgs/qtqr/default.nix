{
  lib,
  python3Packages,
  fetchFromGitHub,
  qrencode,
  zbar,
  qt5,
}:
python3Packages.buildPythonApplication rec {
  pname = "qtqr";
  version = "2.1-unstable-2026-10-25";

  pyproject = true;

  src = fetchFromGitHub {
    owner = "gjedeer";
    repo = "qtqr";
    rev = "665c4406fed7af6394ddd04f4e51ff23681e0d60";
    hash = "sha256-Gziy83vXNw1fNZTKuieiQm/SGO2ApXa9i0wBtAHrWqY=";
  };

  build-system = with python3Packages; [
    setuptools
  ];

  propagatedBuildInputs = with python3Packages; [
    pillow
    pyqt5
    zbar
  ];

  buildInputs = [
    qrencode
    zbar
    qt5.qtmultimedia
  ];

  nativeBuildInputs = [
    qt5.wrapQtAppsHook
  ];

  # The setup.py only installs qrtools module, we need to install qtqr.py manually
  postInstall = ''
        install -Dm755 qtqr.py $out/bin/qtqr
        install -Dm644 icon.png $out/share/pixmaps/qtqr.png
        install -Dm644 logo_a_la_faenza.svg $out/share/icons/hicolor/scalable/apps/qtqr.svg
      
        # Install translations
        for ts in *.qm; do
          install -Dm644 "$ts" "$out/share/qtqr/$ts"
        done
      
        # Create desktop file
        mkdir -p $out/share/applications
        cat > $out/share/applications/qtqr.desktop <<EOF
    [Desktop Entry]
    Name=QtQR
    GenericName=QR Code Generator
    Comment=Generate and decode QR codes
    Exec=qtqr
    Icon=qtqr
    Terminal=false
    Type=Application
    Categories=Utility;Graphics;
    Keywords=qr;code;barcode;scanner;
    EOF
  '';

  dontWrapQtApps = false;

  preFixup = ''
    makeWrapperArgs+=("''${qtWrapperArgs[@]}")
  '';

  meta = with lib; {
    description = "Qt-based GUI for generating and decoding QR codes";
    longDescription = ''
      QtQR is a Qt-based application for generating and decoding QR codes.
      It provides a graphical interface to qrencode and uses zbar for decoding
      QR codes from image files or webcam.
          
      Features:
      - Generate QR codes from text, URLs, emails, WiFi credentials, and more
      - Decode QR codes from image files
      - Scan QR codes using your webcam
      - Real-time preview of generated QR codes
      - Multiple encoding formats and error correction levels
    '';
    homepage = "https://github.com/gjedeer/qtqr";
    license = licenses.gpl3Plus;
    maintainers = [];
    platforms = platforms.linux;
    mainProgram = "qtqr";
  };
}
