##
# Package: vicinae-wl-switcher
# Purpose: the Vicinae extension for wl — browse wallpapers in a grid and pick
#   one at random, set through the `wl` CLI (transition, resize and upscale
#   preferences are passed straight through).
#
# Vicinae loads extensions from a directory containing `package.json` and the
#   CommonJS command files, so the sources are installed as-is; there is no
#   build step and no dependency tree to resolve.
{
  lib,
  stdenv,
}:

stdenv.mkDerivation {
  pname = "vicinae-wl-switcher";
  version = "0.1.0";

  src = ./wl-switcher;

  dontBuild = true;

  installPhase = ''
    mkdir -p $out
    cp -r . $out/
  '';

  meta = {
    description = "Vicinae extension for wl wallpaper daemon: browse and switch wallpapers";
    homepage = "https://github.com/neg-serg/wl";
    license = lib.licenses.mit;
    platforms = lib.platforms.linux;
  };
}
