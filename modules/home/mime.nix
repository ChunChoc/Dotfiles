{
  config,
  lib,
  osConfig,
  pkgs,
  ...
}:

let
  defaultsFor = desktop: types: lib.genAttrs types (_: [ desktop ]);
  textTypes = [
    "text/plain"
    "text/markdown"
    "text/x-markdown"
    "text/x-log"
    "text/x-patch"
    "text/x-shellscript"
    "text/x-makefile"
    "text/x-nix"
    "text/x-python"
    "text/x-python3"
    "text/x-lua"
    "text/x-go"
    "text/rust"
    "text/x-csrc"
    "text/x-c++src"
    "text/css"
    "text/javascript"
    "text/xml"
    "application/javascript"
    "application/typescript"
    "application/json"
    "application/json5"
    "application/yaml"
    "application/x-yaml"
    "application/toml"
    "application/xml"
  ];
  neovimDesktop = pkgs.makeDesktopItem {
    name = "nvim";
    desktopName = "Neovim";
    icon = "nvim";
    exec = "${lib.getExe config.programs.alacritty.package} -e ${lib.getExe osConfig.programs.neovim.finalPackage} -- %F";
    categories = [
      "Utility"
      "TextEditor"
      "Development"
    ];
    mimeTypes = textTypes;
  };
in
{
  # Dar prioridad por usuario al proveedor FileManager1 de Dux.
  # El MIME de carpetas no decide este D-Bus, que usan otras aplicaciones
  # para "mostrar en carpeta".
  xdg.dataFile."dbus-1/services/org.freedesktop.FileManager1.service".source =
    "${pkgs.dux-files}/share/dbus-1/services/dev.duxlabs.files.FileManager1.service";

  xdg.dataFile."applications/nvim.desktop".source =
    "${neovimDesktop}/share/applications/nvim.desktop";

  xdg.mimeApps = {
    enable = true;
    defaultApplications =
      defaultsFor "nvim.desktop" textTypes
      // defaultsFor "org.pwmt.zathura-pdf-mupdf.desktop" [
        "application/pdf"
        "application/epub+zip"
      ]
      // defaultsFor "imv.desktop" [
        "image/avif"
        "image/bmp"
        "image/gif"
        "image/heif"
        "image/jpeg"
        "image/jxl"
        "image/png"
        "image/svg+xml"
        "image/tiff"
        "image/webp"
      ]
      // defaultsFor "mpv.desktop" [
        "video/mp4"
        "video/mp2t"
        "video/mpeg"
        "video/ogg"
        "video/quicktime"
        "video/vnd.avi"
        "video/webm"
        "video/x-flv"
        "video/x-matroska"
        "video/x-msvideo"
        "video/x-ms-wmv"
      ]
      // defaultsFor "brave-origin.desktop" [
        "application/xhtml+xml"
        "text/html"
      ]
      // defaultsFor "dev.duxlabs.files.desktop" [
        "inode/directory"
        "application/zip"
        "application/x-tar"
        "application/gzip"
        "application/x-compressed-tar"
        "application/x-bzip2"
        "application/x-bzip2-compressed-tar"
        "application/x-xz"
        "application/x-xz-compressed-tar"
        "application/zstd"
        "application/x-zstd-compressed-tar"
        "application/x-lzma"
        "application/x-lzma-compressed-tar"
        "application/x-7z-compressed"
        "application/vnd.rar"
        "application/x-cpio"
      ]
      // lib.optionalAttrs osConfig.myFeatures.office (
        defaultsFor "writer.desktop" [
          "application/msword"
          "application/rtf"
          "application/vnd.oasis.opendocument.text"
          "application/vnd.openxmlformats-officedocument.wordprocessingml.document"
          "text/rtf"
        ]
        // defaultsFor "calc.desktop" [
          "application/vnd.ms-excel"
          "application/vnd.oasis.opendocument.spreadsheet"
          "application/vnd.openxmlformats-officedocument.spreadsheetml.sheet"
          "text/csv"
          "text/tab-separated-values"
        ]
        // defaultsFor "impress.desktop" [
          "application/vnd.ms-powerpoint"
          "application/vnd.oasis.opendocument.presentation"
          "application/vnd.openxmlformats-officedocument.presentationml.presentation"
        ]
        // defaultsFor "draw.desktop" [ "application/vnd.oasis.opendocument.graphics" ]
      );
  };
}
