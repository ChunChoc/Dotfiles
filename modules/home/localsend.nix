{ pkgs, lib, osConfig, ... }:

let
  localsend = pkgs.symlinkJoin {
    name = "localsend-${pkgs.localsend.version}";
    paths = [ pkgs.localsend ];
    nativeBuildInputs = [ pkgs.makeWrapper ];
    inherit (pkgs.localsend) meta;

    # shortcut: restore the paths misquoted by the Nixpkgs wrapper until it is fixed upstream.
    postBuild = ''
      wrapProgram "$out/bin/localsend_app" \
        --prefix LD_LIBRARY_PATH : "${pkgs.localsend}/app/localsend/lib:${lib.makeLibraryPath [ pkgs.zlib ]}"
    '';
  };
in
{
  # App + lanzador de LocalSend, controlados por el mismo flag que abre
  # sus puertos en modules/features/localsend.nix.
  config = lib.mkIf osConfig.myFeatures.localsend {
    home.packages = [ localsend ];

    xdg.dataFile."applications/LocalSend.desktop".text = ''
      [Desktop Entry]
      Categories=GTK;FileTransfer;Utility
      Exec=env GTK_CSD=0 localsend_app %U
      GenericName=An open source cross-platform alternative to AirDrop
      Icon=localsend
      Keywords=Sharing;LAN;Files
      Name=LocalSend
      StartupNotify=true
      StartupWMClass=localsend_app
      Terminal=false
      Type=Application
      Version=1.5
    '';
  };
}
