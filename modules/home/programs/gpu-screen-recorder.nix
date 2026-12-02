{ config, lib, osConfig, pkgs, ... }:

let
  recorder = osConfig.programs.gpu-screen-recorder.ui;
  initialConfig = pkgs.writeText "gsr-config-ui" (builtins.toJSON {
    main.config_file_version = 3;
    replay = {
      time = 90;
      container = "mp4";
      save_directory = config.xdg.userDirs.videos;
      record_options = {
        record_area_option = "HDMI-A-2";
        fps = 60;
        framerate_mode = "cfr";
        codec = "h264";
        audio_codec = "aac";
        video_quality = "custom";
        video_bitrate = 16000;
        record_cursor = false;
        audio_track_item = [{
          name = "";
          audio_inputs = [ "default_output" "default_input" ];
          application_audio_invert = false;
        }];
      };
    };
    # Print y Ctrl+Print ya son atajos de captura de Niri.
    screenshot = lib.genAttrs [
      "take_screenshot_hotkey"
      "take_screenshot_region_hotkey"
      "take_screenshot_window_hotkey"
    ] (_: { key = 0; modifiers = 0; });
  });
in
lib.mkIf recorder.enable {
  home.activation.seedGpuScreenRecorder =
    lib.hm.dag.entryBetween [ "linkGeneration" ] [ "writeBoundary" ] ''
      target=${lib.escapeShellArg "${config.xdg.configHome}/gpu-screen-recorder/config_ui"}
      if [ ! -e "$target" ] && [ ! -L "$target" ]; then
        run install -D -m 600 ${initialConfig} "$target"
      fi
    '';
}
