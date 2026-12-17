{
  lib,
  buildNpmPackage,
  fetchFromGitHub,
  versionCheckHook,

  pins ? builtins.fromJSON (builtins.readFile ./pins.json),
}:
buildNpmPackage (finalAttrs: {
  pname = "playwright-cli";
  inherit (pins) version npmDepsHash;

  src = fetchFromGitHub {
    owner = "microsoft";
    repo = "playwright-cli";
    inherit (pins) rev hash;
  };

  dontNpmBuild = true;

  nativeInstallCheckInputs = [ versionCheckHook ];
  doInstallCheck = true;
  versionCheckProgramArg = "--version";

  meta = {
    description = "Command-line interface for browser automation with Playwright";
    homepage = "https://github.com/microsoft/playwright-cli";
    changelog = "https://github.com/microsoft/playwright-cli/releases/tag/v${finalAttrs.version}";
    license = lib.licenses.asl20;
    mainProgram = "playwright-cli";
    platforms = lib.platforms.linux ++ lib.platforms.darwin;
  };
})
