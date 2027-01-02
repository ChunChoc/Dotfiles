{
  config,
  lib,
  pkgs,
  externalOutputs,
  monitorSettings,
  ...
}:

let
  primaryLogicalWidth = builtins.ceil (monitorSettings.width / monitorSettings.scale);
  renderExternalOutput = output: ''
    output "${output.name}" {
        ${if output ? mode then ''mode "${output.mode}"'' else ""}
        scale ${toString (output.scale or 1)}
        transform "${output.transform or "normal"}"
        position x=${toString (output.positionX or primaryLogicalWidth)} y=${
          toString (output.positionY or 0)
        }
    }
  '';
  initialOutputs = pkgs.writeText "dms-initial-outputs.kdl" ''
    output "${monitorSettings.name}" {
        mode "${toString monitorSettings.width}x${toString monitorSettings.height}@${toString monitorSettings.refreshRate}"
        scale ${toString monitorSettings.scale}
        transform "normal"
        position x=0 y=0
    }
    ${builtins.concatStringsSep "\n" (map renderExternalOutput externalOutputs)}
  '';

  # Son valores iniciales, no archivos que Home Manager mantenga enlazados.
  # Los cambios de barra, tema, pantallas, layout y atajos pertenecen a DMS.
  initialConfig = {
    "dms/settings.json" = ../dotfiles/dms/settings.json;
    # DMS actualiza colorScheme/iconTheme sin sobrescribir fuentes ni estilo.
    "qtengine/config.json" = ../dotfiles/qtengine/config.json;
    "gtk-3.0/settings.ini" = config.xdg.configFile."gtk-3.0/settings.ini".source;
    "gtk-4.0/settings.ini" = config.xdg.configFile."gtk-4.0/settings.ini".source;
    "niri/dms/alttab.kdl" = ../dotfiles/niri/dms/alttab.kdl;
    "niri/dms/binds.kdl" = ../dotfiles/niri/dms/binds.kdl;
    "niri/dms/cursor.kdl" = ../dotfiles/niri/dms/cursor.kdl;
    "niri/dms/layout.kdl" = ../dotfiles/niri/dms/layout.kdl;
    "niri/dms/windowrules.kdl" = ../dotfiles/niri/dms/windowrules.kdl;
    "niri/dms/wpblur.kdl" = ../dotfiles/niri/dms/wpblur.kdl;
  };

  # El estado existente no se toca. Estos defaults solo sirven para una
  # primera instalación; no hay servicios que los reimpongan al iniciar sesión.
  initialSession = pkgs.writeText "dms-initial-session.json" (
    builtins.toJSON {
      wallpaperPath = "${config.home.homeDirectory}/Pictures/Wallpapers/nix-magenta-blue-1920x1080.png";
      terminalOverride = "alacritty";
      isLightMode = false;
      wallpaperTransition = "disc";
      includedTransitions = [ "disc" ];
      wallpaperCyclingInterval = 3600;
      nightModeEnabled = true;
      nightModeTemperature = 3700;
      nightModeHighTemperature = 6500;
      nightModeAutoEnabled = true;
      nightModeAutoMode = "time";
      nightModeStartHour = 18;
      nightModeStartMinute = 0;
      nightModeEndHour = 6;
      nightModeEndMinute = 0;
      nightModeUseIPLocation = false;
    }
  );

  seedMutableConfig = pkgs.writeShellScript "dms-seed-mutable-config" ''
    set -eu
    export PATH="${lib.makeBinPath [ pkgs.coreutils ]}"
    config_home="$1"
    state_home="$2"

    seed_file() {
      local target="$1" initial="$2" source resolved tmp
      if [ -L "$target" ]; then
        resolved="$(readlink -f "$target" || true)"
        case "$resolved" in
          /nix/store/*)
            # Migración: conservar el contenido activo, no la nueva plantilla.
            source="$target"
            ;;
          *)
            # Los enlaces personales fuera de la store siguen siendo suyos.
            return 0
            ;;
        esac
      elif [ -e "$target" ]; then
        return 0
      else
        source="$initial"
      fi

      mkdir -p "$(dirname "$target")"
      tmp="$(mktemp "$target.XXXXXX")"
      if install -m 0644 "$source" "$tmp" && mv -T "$tmp" "$target"; then
        return 0
      else
        rm -f "$tmp"
        return 1
      fi
    }

    migrate_file() {
      local target="$1" tmp
      shift
      [ -f "$target" ] && [ ! -L "$target" ] || return 0
      tmp="$(mktemp "$target.XXXXXX")"
      if "$@" "$target" > "$tmp" \
        && chmod --reference="$target" "$tmp" && mv -T "$tmp" "$target"; then
        :
      else
        rm -f "$tmp"
        return 1
      fi
    }

    seed_outputs() {
      local target="$config_home/niri/dms/outputs.kdl"
      local legacy="$config_home/niri/monitors.kdl" resolved tmp
      if [ -L "$target" ] && [ -r "$legacy" ]; then
        resolved="$(readlink -f "$target" || true)"
        case "$resolved" in
          /nix/store/*)
            # Antes había dos archivos: panel interno y pantallas externas.
            # Consolidarlos una vez evita que el panel fijo anule la GUI.
            tmp="$(mktemp "$target.XXXXXX")"
            if cat "$legacy" "$target" > "$tmp" \
              && chmod 0644 "$tmp" && mv -T "$tmp" "$target"; then
              return 0
            else
              rm -f "$tmp"
              return 1
            fi
            ;;
        esac
      fi
      seed_file "$target" "${initialOutputs}"
    }

    seed_outputs
    ${lib.concatStringsSep "\n" (
      lib.mapAttrsToList (
        name: source:
        ''seed_file "$config_home"/${lib.escapeShellArg name} ${lib.escapeShellArg "${source}"}''
      ) initialConfig
    )}
    seed_file "$state_home/dms/session.json" "${initialSession}"

    # Actualizar una sola vez nuestros antiguos atajos y la regla de blur,
    # conservando el resto de los archivos que edita la GUI de DMS.
    migration="$state_home/dms/migrations/alacritty-v1"
    if [ ! -e "$migration" ]; then
      migrate_file "$config_home/niri/dms/binds.kdl" ${pkgs.gnused}/bin/sed \
        -e 's/spawn "gapplication" "launch" "com.mitchellh.ghostty";/spawn "alacritty";/' \
        -e '\|^    // Por activación D-Bus contra el daemon de Ghostty: lanzar el binario$|d' \
        -e '\|^    // directo tarda ~900 ms en abrir la ventana, así tarda ~120 ms\.$|d'
      migrate_file "$config_home/niri/dms/windowrules.kdl" ${pkgs.gnused}/bin/sed \
        -e 's/com\\\\\.mitchellh\\\\\.ghostty/Alacritty/g' \
        -e 's/com\\\.mitchellh\\\.ghostty/Alacritty/g'

      # DMS ya abierto puede no tener el nuevo $TERMINAL en su entorno.
      # Elegir Alacritty sin cambiar una preferencia explícita por otra terminal.
      session="$state_home/dms/session.json"
      if [ ! -L "$session" ] && ${pkgs.jq}/bin/jq -e \
        '(.terminalOverride // "") == "" or .terminalOverride == "ghostty"' "$session" >/dev/null; then
        tmp="$(mktemp "$session.XXXXXX")"
        if ${pkgs.jq}/bin/jq '.terminalOverride = "alacritty"' "$session" > "$tmp" \
          && chmod --reference="$session" "$tmp" && mv -T "$tmp" "$session"; then
          :
        else
          rm -f "$tmp"
          exit 1
        fi
      fi
      mkdir -p "$(dirname "$migration")"
      touch "$migration"
    fi

    # Habilitar una sola vez el tema nativo de Alacritty en instalaciones
    # existentes. Después, la preferencia vuelve a pertenecer a la GUI.
    migration="$state_home/dms/migrations/alacritty-dynamic-theme-v1"
    settings="$config_home/dms/settings.json"
    if [ ! -e "$migration" ] && [ ! -L "$settings" ]; then
      tmp="$(mktemp "$settings.XXXXXX")"
      if ${pkgs.jq}/bin/jq '.matugenTemplateAlacritty = true' "$settings" > "$tmp" \
        && chmod --reference="$settings" "$tmp" && mv -T "$tmp" "$settings"; then
        mkdir -p "$(dirname "$migration")"
        touch "$migration"
      else
        rm -f "$tmp"
        exit 1
      fi
    fi

    migration="$state_home/dms/migrations/dux-icons-and-print-v1"
    if [ ! -e "$migration" ]; then
      migrate_file "$config_home/niri/dms/binds.kdl" ${pkgs.gnused}/bin/sed \
        's/^    Print { screenshot; }$/    Print repeat=false { spawn "dms" "screenshot" "draw"; }/'
      mkdir -p "$(dirname "$migration")"
      touch "$migration"
    fi

    migration="$state_home/dms/migrations/papirus-icons-v1"
    if [ ! -e "$migration" ]; then
      for gtk in gtk-3.0 gtk-4.0; do
        migrate_file "$config_home/$gtk/settings.ini" ${pkgs.gnused}/bin/sed \
          -e '/^gtk-icon-theme-name=/d' \
          -e '$a gtk-icon-theme-name=Papirus-Dark-Accent'
      done
      migrate_file "$config_home/qtengine/config.json" ${pkgs.jq}/bin/jq \
        '.theme.iconTheme = "Papirus-Dark-Accent"'
      migrate_file "$config_home/dms/settings.json" ${pkgs.jq}/bin/jq \
        'del(.iconTheme) | .iconThemeDark = "Papirus-Dark-Accent" | .iconThemeLight = "Papirus-Dark-Accent"'
      mkdir -p "$(dirname "$migration")"
      touch "$migration"
    fi

  '';
in
{
  # Hay que convertir los enlaces antiguos ANTES de que linkGeneration intente
  # retirarlos. Al ser archivos normales, su limpieza ya no los elimina.
  # `run` respeta el dry-run de Home Manager.
  home.activation.seedDmsMutableConfig =
    lib.hm.dag.entryBetween
      [ "linkGeneration" ]
      [
        "writeBoundary"
      ]
      ''run "${seedMutableConfig}" "${config.xdg.configHome}" "${config.xdg.stateHome}"'';
}
