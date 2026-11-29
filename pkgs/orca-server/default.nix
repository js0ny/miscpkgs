{
  lib,
  stdenvNoCC,
  buildFHSEnv,
  fetchurl,
}:
let
  pname = "orca-server";
  version = "1.4.282";

  unwrapped = stdenvNoCC.mkDerivation {
    pname = "${pname}-unwrapped";
    inherit version;

    src = fetchurl {
      url = "https://github.com/stablyai/orca/releases/download/v${version}/orca-server-linux-x64.tar.gz";
      hash = "sha256-CuCedX5dPIbE57lgNkUhpmiNuE1zvevOwZXcZYr4EjA=";
    };

    dontBuild = true;
    # Orcad validates its bundled runtime and expects the upstream layout.
    dontFixup = true;

    installPhase = ''
      runHook preInstall
      mkdir -p "$out"
      cp -a . "$out/"
      runHook postInstall
    '';
  };
in
buildFHSEnv {
  inherit pname version;
  executableName = "orca-ide";
  runScript = "${unwrapped}/bin/orca-ide";
  targetPkgs = pkgs: [ pkgs.stdenv.cc.cc.lib ];

  passthru = { inherit unwrapped; };

  meta = {
    description = "Standalone Orca server and CLI";
    homepage = "https://orca.dev/docs/remote-servers";
    license = lib.licenses.mit;
    mainProgram = "orca-ide";
    platforms = [ "x86_64-linux" ];
    sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
  };
}
