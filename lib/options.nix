{ config, lib, ... }:

{
  options.myFeatures = {
    development = lib.mkEnableOption "herramientas de desarrollo y programación";
    gaming = {
      steam = lib.mkEnableOption "Steam con Proton, gamemode y gamescope";
      minecraft = lib.mkEnableOption "Minecraft Java con Prism Launcher";
    };
    communication = lib.mkEnableOption "apps de comunicación y mensajería";
    office = lib.mkEnableOption "apps de oficina y documentos";
    virtualization = lib.mkEnableOption "máquinas virtuales con KVM/QEMU";
    localsend = lib.mkEnableOption "LocalSend con permiso temporal de red";
    networkLab = lib.mkEnableOption "laboratorio de redes (Cisco Packet Tracer)";
    printing = lib.mkEnableOption "impresión por CUPS (Canon PIXMA G2170 por USB)";
    hyperframes = lib.mkEnableOption "HyperFrames: videos desde HTML (CLI + skills para agentes)";

    batteryChargeLimit = lib.mkOption {
      type = lib.types.nullOr (lib.types.ints.between 1 100);
      default = null;
      example = 90;
      description = "Límite de carga de batería en % (null = sin límite). "
        + "Aplica a todas las baterías que soporten charge_control_end_threshold.";
    };
  };
}
