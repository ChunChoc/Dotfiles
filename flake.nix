{
  description = "Flake para NixOS Unstable + Home Manager";

  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs/nixos-unstable";
    home-manager.url = "github:nix-community/home-manager/master";
    home-manager.inputs.nixpkgs.follows = "nixpkgs";
    # Solo OpenCode V2: recetas más recientes, fijadas en flake.lock.
    # No habilitar cachés ni claves de confianza de terceros automáticamente.
    llm-agents = {
      url = "github:numtide/llm-agents.nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    anthropic-skills = {
      url = "github:anthropics/skills";
      flake = false;
    };
    cloudflare-security-audit-skill = {
      url = "github:cloudflare/security-audit-skill";
      flake = false;
    };
    ponytail-skill = {
      url = "github:DietrichGebert/ponytail";
      flake = false;
    };
    # Skills de HyperFrames (videos con HTML). Fijado a un tag: debe coincidir con
    # la versión de la CLI en pkgs/hyperframes (se verifica al evaluar).
    hyperframes = {
      url = "github:heygen-com/hyperframes/v0.9.39";
      flake = false;
    };
  };

  outputs =
    {
      self,
      nixpkgs,
      home-manager,
      ...
    }@inputs:
    let
      # Función helper para crear configuraciones de host
      mkHost =
        {
          hostname,
          monitorSettings,
          externalOutputs ? [ ],
        }:
        nixpkgs.lib.nixosSystem {
          system = "x86_64-linux";

          specialArgs = { inherit inputs monitorSettings externalOutputs; };

          modules = [
            ./hosts/${hostname}/default.nix

            # Módulos comunes a todos los hosts
            ./lib/options.nix
            ./modules/core
            ./modules/features
            ./modules/desktop.nix

            home-manager.nixosModules.home-manager
            {
              home-manager.useGlobalPkgs = true;
              home-manager.useUserPackages = true;
              home-manager.backupFileExtension = "backup";
              home-manager.extraSpecialArgs = { inherit inputs monitorSettings externalOutputs; };
              home-manager.users.chunchoc = import ./modules/home/default.nix;
            }
          ];
        };
    in
    {
      nixosConfigurations = {

        # Thinkpad - trabajo y programación
        thinkpad = mkHost {
          hostname = "thinkpad";
          monitorSettings = {
            name = "eDP-1"; # Cambiar según tu monitor
            width = 1920;
            height = 1080;
            refreshRate = "60.001"; # el panel reporta 60.001 Hz; con "60" niri no lo encuentra
            scale = 1.2;
          };
          externalOutputs = [
            {
              name = "PNP(AOC) 24G50F 2S7R9HA004013";
              mode = "1920x1080@120";
              scale = 1;
            }
          ];
        };

      };
    };
}
