{ pkgs, ... }:

let
  # Teclas muertas (el acento del layout latam) en aplicaciones GTK.
  #
  # GTK bajo Wayland elige por defecto el contexto de entrada "wayland", que
  # espera que la composición la provea un método de entrada del compositor.
  # niri anuncia zwp_text_input_manager_v3 pero no compone nada por su cuenta,
  # solo hace de puente hacia un IME; sin ninguno corriendo la tecla muerta se
  # descarta y la vocal llega pelada (´ + a daba "a" en vez de "á").
  #
  # gtk-im-context-simple compone en el propio cliente. El problema se detectó
  # en un cliente GTK, pero afecta a cualquier app GTK bajo este compositor.
  # Se conserva para esas aplicaciones; Alacritty no depende de GTK.
  #
  # Efecto secundario: desactiva los IME (fcitx, ibus). No usas ninguno; si
  # algún día ocupas escritura china o japonesa, esto es lo primero que quitar.
  gtkImModule = {
    GTK_IM_MODULE = "gtk-im-context-simple";
  };
in

{
  # Variables de entorno visuales
  home.sessionVariables = {
    GDK_BACKEND = "wayland";
    QT_QPA_PLATFORM = "wayland";
    GTK_CSD = "0";
  }
  // gtkImModule;

  # Las de arriba solo llegan a lo que arranca desde el shell o desde niri:
  # home.sessionVariables escribe hm-session-vars.sh, que systemd no lee. Los
  # units de usuario se alimentan de ~/.config/environment.d, y ahí solo
  # escribe systemd.user.sessionVariables. Por eso el módulo de entrada va
  # declarado en los dos sitios para que las aplicaciones GTK iniciadas como
  # servicios de usuario también compongan las teclas muertas correctamente.
  systemd.user.sessionVariables = gtkImModule;

  # DMS crea sus copias editables de adw-gtk3 y actualiza los colores nativos.
  # No fijar gtk-theme ni color-scheme: esas preferencias pertenecen a DMS.
  home.packages = [ pkgs.adw-gtk3 ];

  qt = {
    enable = true;
    platformTheme = {
      name = "qtengine";
      package = pkgs.qtengine;
    };
  };

  # Configuración del puntero (Cursor)
  home.pointerCursor = {
    enable = true;
    gtk.enable = true;
    x11.enable = true;
    name = "Bibata-Modern-Classic";
    package = pkgs.bibata-cursors;
    size = 24;
  };

  # Tipografía/iconos declarativos; paleta y modo claro/oscuro de DMS.
  gtk = {
    enable = true;
    iconTheme = {
      name = "Papirus-Dark-Accent";
      package = pkgs.catppuccin-papirus-folders.override {
        flavor = "mocha";
        accent = "mauve";
      };
    };
    # La fuente de la INTERFAZ de las apps GTK: menús, botones, etiquetas y
    # sobre todo los diálogos de abrir/guardar. Es la misma que usa DMS
    # (settings.json, "fontFamily"), así que el diálogo de guardar de Brave y la
    # barra del escritorio se leen con la misma letra.
    #
    # Antes era JetBrainsMono Nerd Font: una monoespaciada de programar haciendo
    # de fuente de interfaz. Se queda solo donde hay código, que es la terminal
    # (programs/alacritty.nix, con su propia configuración de fuente y ajena a
    # esto) y el `monospace-font-name` de aquí abajo.
    #
    # Roboto Flex está instalada a nivel de sistema en core/fonts.nix, que es
    # donde tiene que estar para que la vean tanto Qt (DMS) como fontconfig.
    #
    # Esta opción no escribe en un solo sitio: home-manager la vuelca en el
    # settings.ini de GTK3 y GTK4 y, además, en el font-name de dconf
    # (modules/misc/gtk/gtk3.nix:162). Hacen falta los dos para las apps GTK y
    # los procesos de GNOME que leen la configuración por gsettings. El
    # selector de archivos ahora es Dux Files y sigue la tipografía de DMS.
    font = {
      name = "Roboto Flex";
      size = 11;
    };
    # DMS reconoce este opt-in aunque Home Manager enlace gtk.css a la store.
    # GTK3 recibe la paleta desde las copias adw-gtk3 gestionadas por DMS.
    gtk4.extraCss = ''@import url("dank-colors.css");'';
  };

  # programs/dms.nix inicializa estos archivos sin enlazarlos a la store:
  # DMS escribe el nombre del tema cada vez que cambia la paleta.
  xdg.configFile."gtk-3.0/settings.ini".enable = false;
  xdg.configFile."gtk-4.0/settings.ini".enable = false;

  # Ajustes para aplicaciones GNOME/GTK
  dconf.settings = {
    "org/gnome/desktop/wm/preferences".button-layout = "appmenu:";

    "org/gnome/desktop/interface" = {
      # El `font-name` NO se pone aquí: lo escribe home-manager a partir de
      # `gtk.font` de arriba, y declararlo en los dos sitios daría un conflicto
      # de claves duplicadas en dconf.
      #
      # El monoespaciado sí, porque `gtk.font` no lo cubre y sin esto queda al
      # valor de fábrica de GNOME (Source Code Pro), que ni siquiera está
      # instalada: cualquier app GTK que pida "monospace" acabaría en la
      # sustituta que le tocara. Aquí no hay interfaz que valga, es texto de
      # código, así que se queda JetBrains Mono igual que la terminal.
      monospace-font-name = "JetBrainsMono Nerd Font 11";
    };
  };
}
