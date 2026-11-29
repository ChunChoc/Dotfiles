{
  lib,
  stdenvNoCC,
  fetchurl,
  makeWrapper,
  nodejs-slim,
  versionCheckHook,
}:

stdenvNoCC.mkDerivation (finalAttrs: {
  pname = "chrome-devtools-mcp";
  version = "1.14.0";

  # El tarball oficial ya trae las dependencias empaquetadas.
  src = fetchurl {
    url = "https://registry.npmjs.org/chrome-devtools-mcp/-/chrome-devtools-mcp-${finalAttrs.version}.tgz";
    hash = "sha256-bC6yvfxN0O12KAT+CGibjcIXu5NaWD4CN8nMNHzez4o=";
  };
  sourceRoot = "package";

  nativeBuildInputs = [ makeWrapper ];
  dontBuild = true;

  installPhase = ''
    runHook preInstall

    mkdir -p "$out/lib/chrome-devtools-mcp" "$out/bin"
    cp -r out package.json "$out/lib/chrome-devtools-mcp/"
    install -Dm644 LICENSE "$out/share/licenses/chrome-devtools-mcp/LICENSE"
    makeWrapper ${lib.getExe nodejs-slim} "$out/bin/chrome-devtools-mcp" \
      --add-flags "$out/lib/chrome-devtools-mcp/out/Default/gen/src/bin/chrome-devtools-mcp.js"

    runHook postInstall
  '';

  doInstallCheck = true;
  nativeInstallCheckInputs = [ versionCheckHook ];

  meta = {
    description = "Chrome DevTools Model Context Protocol server";
    homepage = "https://github.com/ChromeDevTools/chrome-devtools-mcp";
    license = lib.licenses.asl20;
    mainProgram = "chrome-devtools-mcp";
  };
})
