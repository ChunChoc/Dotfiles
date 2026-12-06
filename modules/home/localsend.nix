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
  launchLocalSend = pkgs.writeShellApplication {
    name = "localsend-launch";
    runtimeInputs = with pkgs; [ gawk networkmanager util-linux zenity ];
    text = ''
      export LC_ALL=C
      connections=$(nmcli -t --escape no -f DEVICE,TYPE,STATE,CON-PATH device status |
        awk -F: '$2 ~ /^(wifi|ethernet)$/ && $3 == "connected" && $4 != "" { print $1 ":" $4 }')
      if [[ -z "$connections" ]]; then
        zenity --error --title=LocalSend --text='No hay una conexión activa por Wi-Fi o cable.'
        exit 1
      fi
      readarray -t choices <<< "$connections"
      selected="''${choices[0]}"
      if [[ "''${#choices[@]}" -gt 1 ]]; then
        rows=()
        for choice in "''${choices[@]}"; do
          iface="''${choice%%:*}"
          name=$(nmcli --escape no -g GENERAL.CONNECTION device show "$iface")
          rows+=("$choice" "$name" "$iface")
        done
        if ! selected=$(zenity --list --title=LocalSend --text='Elige la red para los próximos 15 minutos.' \
          --column=ID --column=Red --column=Interfaz --hide-column=1 --print-column=1 -- "''${rows[@]}"); then
          exit 0
        fi
        [[ -n "$selected" ]] || exit 0
      fi

      iface="''${selected%%:*}"
      connection="''${selected#*:}"
      if message=$(/run/wrappers/bin/pkexec --disable-internal-agent \
        /run/current-system/sw/bin/localsend-permit "$iface" "$connection" 2>&1); then
        export GTK_CSD=0
        exec flock --nonblock --conflict-exit-code 0 --close \
          "$XDG_RUNTIME_DIR/localsend-app.lock" ${localsend}/bin/localsend_app "$@"
      else
        result=$?
        if [[ "$result" != 126 ]]; then
          zenity --error --no-markup --title=LocalSend \
            --text="''${message:-No se pudo abrir el permiso de red para LocalSend.}"
        fi
        exit "$result"
      fi
    '';
  };
in
{
  # El permiso temporal del lanzador se aplica en modules/features/localsend.nix.
  config = lib.mkIf osConfig.myFeatures.localsend {
    home.packages = [ localsend ];

    xdg.dataFile."applications/LocalSend.desktop".text = ''
      [Desktop Entry]
      Categories=GTK;FileTransfer;Utility
      Exec=${lib.getExe launchLocalSend} %U
      GenericName=An open source cross-platform alternative to AirDrop
      Icon=localsend
      Keywords=Sharing;LAN;Files
      Name=LocalSend (15 min)
      StartupNotify=true
      StartupWMClass=localsend_app
      Terminal=false
      Type=Application
      Version=1.5
    '';
  };
}
