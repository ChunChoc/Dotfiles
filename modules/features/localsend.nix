{ config, lib, pkgs, ... }:

let
  windowFile = "/run/localsend-interface";
  lockWindow = ''
    exec 9>/run/localsend.lock
    flock -x 9
  '';
  closeWindow = ''
    close_window() {
      local failed=0
      ipset flush localsend4 || failed=1
      ipset flush localsend6 || failed=1
      if [[ "$failed" == 0 ]]; then
        rm -f ${windowFile}
      fi
      return "$failed"
    }
  '';
  windowInputs = with pkgs; [ coreutils ipset util-linux ];

  permit = pkgs.writeShellApplication {
    name = "localsend-permit";
    runtimeInputs = windowInputs ++ [ pkgs.networkmanager ];
    text = ''
      iface="''${1:-}"
      connection="''${2:-}"
      if [[ $# != 2 || ! "$iface" =~ ^[a-zA-Z0-9][a-zA-Z0-9_.-]{0,14}$ ||
            ! "$connection" =~ ^/org/freedesktop/NetworkManager/ActiveConnection/[0-9]+$ ]]; then
        echo 'Interfaz o conexión no válida.' >&2
        exit 1
      fi

      export LC_ALL=C
      ${lockWindow}
      ${closeWindow}
      check_connection() {
        local details
        local -a device
        details=$(nmcli --escape no -g GENERAL.TYPE,GENERAL.STATE,GENERAL.CON-PATH device show "$iface")
        readarray -t device <<< "$details"
        if [[ ( "''${device[0]:-}" != wifi && "''${device[0]:-}" != ethernet ) ||
              "''${device[1]:-}" != '100 (connected)' || "''${device[2]:-}" != "$connection" ]]; then
          echo 'La conexión elegida ya no está activa.' >&2
          return 1
        fi
      }
      check_connection
      addresses=$(nmcli --terse --mode multiline --escape no \
        --fields IP4.ADDRESS,IP6.ADDRESS device show "$iface" | cut -d: -f2-)
      if [[ -z "$addresses" ]]; then
        echo 'La conexión elegida no tiene una dirección IP.' >&2
        exit 1
      fi

      close_window
      trap close_window EXIT
      printf '%s\n' "$iface" > ${windowFile}
      while IFS= read -r address; do
        if [[ ! "$address" =~ ^[0-9a-fA-F:.]+/[1-9][0-9]*$ ]]; then
          echo 'La conexión devolvió un prefijo de red no válido.' >&2
          exit 1
        fi
        if [[ "$address" == *:* ]]; then
          ipset -exist add localsend6 "$address,$iface"
        else
          ipset -exist add localsend4 "$address,$iface"
        fi
      done <<< "$addresses"
      check_connection
      trap - EXIT
    '';
  };

  revoke = pkgs.writeShellApplication {
    name = "localsend-revoke-on-disconnect";
    runtimeInputs = windowInputs;
    text = ''
      case "''${2:-}" in pre-up | pre-down | down) ;; *) exit 0 ;; esac
      ${lockWindow}
      ${closeWindow}
      if [[ -f ${windowFile} && "$(< ${windowFile})" == "$1" ]]; then
        close_window
      fi
    '';
  };
in
{
  config = lib.mkIf config.myFeatures.localsend {
    environment.systemPackages = [ permit ];

    networking.firewall.extraCommands = ''
      ${lib.getExe pkgs.ipset} -exist create localsend4 hash:net,iface family inet timeout 900
      ${lib.getExe pkgs.ipset} -exist create localsend6 hash:net,iface family inet6 timeout 900

      # Aplicar antes de confiar en interfaces y en conexiones ya establecidas.
      for protocol in tcp udp; do
        match=(-p "$protocol" --dport 53317)
        ip46tables -I nixos-fw ! -i lo "''${match[@]}" -j DROP
        ip46tables -I nixos-fw "''${match[@]}" -m conntrack \
          --ctstate ESTABLISHED,RELATED --ctdir REPLY -j nixos-fw-accept
        iptables -w -I nixos-fw "''${match[@]}" \
          -m set --match-set localsend4 src,src -j nixos-fw-accept
        ${lib.optionalString config.networking.enableIPv6 ''
          ip6tables -w -I nixos-fw "''${match[@]}" \
            -m set --match-set localsend6 src,src -j nixos-fw-accept
        ''}
      done
    '';

    networking.networkmanager.dispatcherScripts = map (type: {
      inherit type;
      source = lib.getExe revoke;
    }) [ "pre-up" "pre-down" "basic" ];
  };
}
