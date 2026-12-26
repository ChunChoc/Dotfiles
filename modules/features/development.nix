{
  config,
  inputs,
  lib,
  pkgs,
  ...
}:

let
  opencodePackage = pkgs.callPackage ../../pkgs/opencode {
    upstream = inputs.llm-agents.packages.${pkgs.stdenv.hostPlatform.system}.opencode2;
  };

  claudePackage = pkgs.symlinkJoin {
    name = "claude-code-${pkgs.claude-code.version}";
    paths = [ pkgs.claude-code ];
    nativeBuildInputs = [ pkgs.makeWrapper ];
    # Nixpkgs desactiva el autoactualizador de Claude, pero reactiva el de plugins.
    postBuild = ''
      wrapProgram "$out/bin/claude" --set-default FORCE_AUTOUPDATE_PLUGINS 0
    '';
    inherit (pkgs.claude-code) meta;
  };
in
{
  config = lib.mkIf config.myFeatures.development {
    # Let editor-downloaded language servers run on NixOS when they expect
    # the conventional Linux dynamic linker at /lib64/ld-linux-x86-64.so.2.
    programs.nix-ld = {
      enable = true;
      libraries = with pkgs; [
        openssl
        stdenv.cc.cc
      ];
    };

    # Editores, LSP de Nix y agentes AI a nivel sistema. Su configuración
    # de usuario (Claude, OpenCode, skills) vive en modules/home/programs
    # gated con el mismo flag vía osConfig.
    environment.systemPackages = with pkgs; [
      nil
      nixd
      vtsls
      opencodePackage
      claudePackage
      # Entornos de desarrollo por proyecto (devenv.nix): paquetes, servicios
      # (Postgres, Mailpit...) y procesos con `devenv up`, integrado con direnv.
      # shortcut: usar libgit2 1.x sólo en devenv hasta que nixpkgs corrija #606560.
      (devenv.override {
        nixVersions = pkgs.nixVersions // {
          nixComponents_git = pkgs.nixVersions.nixComponents_git.overrideScope (
            _final: _prev: { inherit (pkgs) libgit2; }
          );
        };
      })
    ];
  };
}
