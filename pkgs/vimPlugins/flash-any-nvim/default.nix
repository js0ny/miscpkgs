{
  fetchFromGitHub,
  pins ? builtins.fromJSON (builtins.readFile ./pins.json),
  stdenv,
  vimUtils,
  vimPlugins,
  lib,
}:
vimUtils.buildVimPlugin {
  pname = "flash-any-nvim";
  inherit (pins) version;
  src = fetchFromGitHub {
    owner = "dirichy";
    repo = "flash-any.nvim";
    inherit (pins) rev hash;
  };
  dependencies = [ vimPlugins.flash-nvim ];

  # build_worker.lua is a standalone script run via `nvim --clean -l`, not a
  # requireable module; it asserts on arg[1] at load time.
  nvimSkipModules = [ "flash-any.build_worker" ];

  # Upstream: https://github.com/dirichy/flash-any.nvim. The dictionary worker
  # only restores 'runtimepath', but under Home Manager/nixpkgs wrappers plugin
  # modules resolve via 'packpath', which stays empty under `nvim --clean`;
  # pass it along so require("flash-any.build") works in the worker.
  postPatch = ''
    substituteInPlace lua/flash-any/build.lua \
      --replace-fail "runtimepath = vim.o.runtimepath })" \
        "runtimepath = vim.o.runtimepath, packpath = vim.o.packpath })"
    substituteInPlace lua/flash-any/build_worker.lua \
      --replace-fail "vim.o.runtimepath = request.runtimepath" \
        "vim.o.runtimepath = request.runtimepath
if request.packpath then
	vim.o.packpath = request.packpath
end"
  '';

  # Upstream dropped its Makefile: lua/flash-any/compiler.lua compiles the C core
  # inside Neovim on first use. Mirror that command so the store ships a prebuilt
  # native.so instead of attempting a read-only rebuild at runtime.
  buildPhase = ''
    runHook preBuild
    cc -O3 -std=c99 -Wall -Wextra -Werror -Ivendor/luajit -fPIC \
      ${
        if stdenv.hostPlatform.isDarwin then
          "-bundle -undefined dynamic_lookup"
        else
          "-shared"
      } \
      src/native.c src/binary.c src/scan.c src/trie.c \
      -o lua/flash-any/native.so
    runHook postBuild
  '';

  # compiler.lua treats native.so as stale unless it is newer than every input;
  # cp -r resets mtimes, so re-stamp it after install.
  postInstall = ''
    touch $out/lua/flash-any/native.so
  '';

  meta = {
    description = "Jump to Chinese, symbols, emoji, and other characters with familiar encodings";
    homepage = "https://github.com/dirichy/flash-any.nvim";
    # Plugin code, LuaJIT headers, and demo artwork are MIT.
    # Unicode 17 grapheme data and the bundled Latin table are Unicode License v3.
    license = [
      lib.licenses.mit
      lib.licenses.unicode-30
    ];
    sourceProvenance = [ lib.sourceTypes.fromSource ];
  };
}
