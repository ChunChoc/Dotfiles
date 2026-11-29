{ ... }:

{
  xdg.configFile."fish/themes/dms.theme".source = ../dotfiles/fish/themes/dms.theme;

  programs.starship = {
    enable = true;
    enableFishIntegration = true;
  };

  programs.zoxide = {
    enable = true;
    enableFishIntegration = true;
  };

  programs.fish = {
    enable = true;

    shellAbbrs = {
      cd = "z";
      ls = "eza --icons --group-directories-first";
      ll = "eza -l --icons --group-directories-first";
      cat = "bat";
      grep = "rg";
      root = "run0 --background=";
    };

    functions = {
      sudo = ''
        run0 --background= $argv
      '';

      sudoreal = ''
        command sudo $argv
      '';

      ff = ''
        fd --hidden --exclude .git | fzf
      '';

      vf = ''
         set file (ff)
        test -n "$file"; and nvim "$file"
      '';

      bf = ''
        set file (ff)
        test -n "$file"; and bat "$file"
      '';

      cf = ''
        set file (ff)
        test -n "$file"; and cd (dirname "$file")
      '';

      update = ''
        run0 --background= nixos-rebuild switch --flake ~/Dotfiles#(hostname)
      '';

      upgrade = ''
        if not isatty stdin
          printf 'upgrade requiere una terminal para confirmar la activación.\n' >&2
          return 1
        end

        set -l repo "$HOME/Dotfiles"
        set -l host (hostname); or return
        nix flake update --flake "$repo"; or return
        set -l reviewed_lock (sha256sum "$repo/flake.lock"); or return

        printf '\nPreparando la generación de %s…\n' "$host"
        set -l candidate (nix build --no-link --print-out-paths --no-update-lock-file \
          "$repo#nixosConfigurations.$host.config.system.build.toplevel"); or return
        set -l active_system (readlink -f /run/current-system); or return
        set -l changes (nix store diff-closures "$active_system" "$candidate"); or return

        set -l pager cat
        set -l use_color false
        if isatty stdout
          set pager less -FRX
          set use_color true
        end

        begin
          $use_color; and set_color --bold
          printf '\n%s · cambios antes de aplicar' "$host"
          $use_color; and set_color --reset
          printf '\n\n'

          if not set -q changes[1]
            printf '  No hay cambios de paquetes que mostrar.\n'
          end

          for change in $changes
            set -l marker '·'
            set -l color normal
            switch "$change"
              case '*: ∅ → *'
                set marker '+'
                set color green
              case '* → ∅' '* → ∅,*'
                set marker '−'
                set color red
              case '* → *'
                set marker '↑'
                set color yellow
            end
            $use_color; and set_color "$color"
            printf ' %s' "$marker"
            $use_color; and set_color --reset
            printf '  %s\n' (string replace -ar '\e\[[0-9;]*m' "" -- "$change")
          end
          printf '\n'
        end | $pager; or return

        read -l -P '¿Aplicar esta generación? [s/N] ' answer; or return
        if not string match -qri '^s[iíÍ]?$' -- "$answer"
          printf 'Sin activar. Puedes revisar flake.lock o aplicar con update.\n'
          return 0
        end

        set -l current_system (readlink -f /run/current-system); or return
        set -l current_lock (sha256sum "$repo/flake.lock"); or return
        if test "$current_system" != "$active_system"; or test "$current_lock" != "$reviewed_lock"
          printf 'El sistema activo o flake.lock cambió durante la revisión. Vuelve a ejecutar upgrade.\n' >&2
          return 1
        end

        git -C "$repo" add flake.lock; or return
        run0 --background= nixos-rebuild switch --store-path "$candidate"
      '';
    };

    interactiveShellInit = ''
       set -g fish_greeting
       fish_config theme choose dms

      # OJO: secrets.env NO se carga aquí a propósito. Exportar las API keys
      # en cada shell las regala a todo proceso hijo (cualquier paquete npm
      # malicioso podría leerlas). Los wrappers MCP (claude.nix) cargan el
      # archivo por sí mismos justo antes de usarlas.

      fastfetch
    '';
  };
}
