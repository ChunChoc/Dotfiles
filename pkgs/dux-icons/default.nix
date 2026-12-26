{
  buildGo127Module,
  fetchFromGitHub,
}:

# DMS 2.2.0 exige el comando para habilitar su generador integrado.
buildGo127Module (finalAttrs: {
  pname = "dux-icons";
  version = "2.2.0";

  src = fetchFromGitHub {
    owner = "duxlabs-dev";
    repo = "dux-icons";
    tag = "v${finalAttrs.version}";
    hash = "sha256-zWdjF1x7T/Oz4GzOBOyqBpu+q7NYyIWInw1fzPGAZac=";
  };

  vendorHash = null;
  subPackages = [ "cmd/dux-icons" ];

  postInstall = ''
    install -Dm644 NOTICE -t "$out/share/doc/dux-icons"
  '';

  meta.mainProgram = "dux-icons";
})
